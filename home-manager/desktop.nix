{ config, pkgs, inputs, lib, ... }:
let
  # A disconnected SSH tunnel can leave a socket inode behind. Check that it
  # accepts connections, not just that it exists. No signing request is made.
  laptopAgentAvailable = pkgs.writeScript "herdr-laptop-agent-available" ''
    #!${pkgs.python3}/bin/python3
    import socket
    import sys

    with socket.socket(socket.AF_UNIX) as agent:
        agent.settimeout(0.25)
        try:
            agent.connect("/home/gabriela/.ssh/herdr-laptop-agent.sock")
        except OSError:
            sys.exit(1)
  '';

  # op-ssh-sign always asks the desktop's 1Password app, which nobody sees while
  # working from the laptop, so a push that signs commits would time out.
  # ssh-keygen takes the same arguments and signs with the agent in
  # SSH_AUTH_SOCK, so it signs through the tunnel when the tunnel is up.
  sshSigner = pkgs.writeShellScript "herdr-ssh-signer" ''
    if ${laptopAgentAvailable}; then
      SSH_AUTH_SOCK=/home/gabriela/.ssh/herdr-laptop-agent.sock exec ${pkgs.openssh}/bin/ssh-keygen "$@"
    fi
    exec /run/current-system/sw/bin/op-ssh-sign "$@"
  '';
in {
  imports = [ ./common.nix ];

  # Herdr's persistent services do not inherit SSH_AUTH_SOCK from the login.
  # OpenSSH resolves this stable socket on every connection, including Git
  # fetches from terminals that predate the tunnel. First IdentityAgent wins.
  home.file.".ssh/config".text = lib.mkBefore ''
    Match exec "${laptopAgentAvailable}"
        IdentityAgent /home/gabriela/.ssh/herdr-laptop-agent.sock
  '';

  # libgit2 would bypass OpenSSH's IdentityAgent selection.
  programs.jujutsu.settings.git.subprocess = lib.mkForce true;

  programs.jujutsu.settings.signing.backends.ssh.program = lib.mkForce "${sshSigner}";
  programs.git.signing.signer = lib.mkForce "${sshSigner}";

  # For X-spawned applications like Doom Emacs
  xsession.profileExtra = ''
    export DOOM_FONT_SIZE=32
    export DOOM_BIG_FONT_SIZE=42
    export POLYBAR_DPI=192
    export POLYBAR_PADDING_RIGHT=40
  '';

  # For shell-spawned applications like Polybar
  home.sessionVariables.POLYBAR_DPI = "192";
  home.sessionVariables.POLYBAR_PADDING_RIGHT = "40";

  herdr.zoom = 1.3;

  programs.mangohud.enable = true;

  # Makima turns the game controller into a desktop remote while it runs, and
  # M-C-g in xmonad stops it so games get the controller back. Makima picks a
  # file by the controller's device name, which it has in Xbox 360 mode. While
  # an app has focus, the file named after its window class replaces the base
  # file's bindings; settings come from the base file only.
  xdg.configFile = let
    toml = pkgs.formats.toml { };
    shared = {
      # Wispr Flow's push-to-talk listens for Caps Lock. Under caps:swapescape
      # the key in the Esc position types Caps Lock, so RT sends that key.
      remap.ABS_RZ = [ "KEY_ESC" ];
      # RB opens a voice note in the daily note, and RT then dictates into it.
      commands.BTN_TR = [ "emacsclient --eval '(my/voice-note)'" ];
      # Start brings Herdr's workspace to the current monitor, as Super+4 does.
      remap.BTN_START = [ "KEY_LEFTMETA" "KEY_4" ];
    };
  in {
    "makima/Microsoft X-Box 360 pad.toml".source =
      toml.generate "makima-controller.toml" (lib.recursiveUpdate shared {
        # In Emacs, Y records an instruction that Pi applies to the selection or
        # the buffer. The kernel reports Y as BTN_WEST.
        commands.BTN_WEST = [ "emacsclient --eval '(my/voice-edit-toggle)'" ];
        # A saves and B discards the voice note in Doom's capture frame, and
        # they keep or undo Pi's voice edit.
        commands.BTN_SOUTH = [ "emacsclient --eval '(progn (my/capture-frame-finish) (my/voice-edit-finish))'" ];
        commands.BTN_EAST = [ "emacsclient --eval '(progn (my/capture-frame-finish t) (my/voice-edit-finish t))'" ];
        settings = {
          # The left stick scrolls like a mouse wheel, by up to 17 notches every
          # LSTICK_SENSITIVITY milliseconds as it tilts further. Inverting makes
          # pushing it up scroll up.
          LSTICK = "scroll";
          LSTICK_SENSITIVITY = "150";
          INVERT_SCROLL_AXIS = "true";
          # The right stick sends one direction at a time, past 40% of its travel.
          RSTICK = "bind";
          RSTICK_DEADZONE = "64";
          "16_BIT_AXIS" = "true";
          GRAB_DEVICE = "true";
        };
      });
    # In Herdr, A sends a dictated prompt to the agent, the right stick's up
    # and down switch agents, and its left and right switch tabs.
    "makima/Microsoft X-Box 360 pad::herdr-app.toml".source =
      toml.generate "makima-controller-herdr.toml" (lib.recursiveUpdate shared {
        remap = {
          BTN_SOUTH = [ "KEY_ENTER" ];
          RSTICK_UP = [ "KEY_LEFTALT" "KEY_UP" ];
          RSTICK_DOWN = [ "KEY_LEFTALT" "KEY_DOWN" ];
          RSTICK_LEFT = [ "KEY_LEFTCTRL" "KEY_PAGEUP" ];
          RSTICK_RIGHT = [ "KEY_LEFTCTRL" "KEY_PAGEDOWN" ];
        };
      });
  };

  systemd.user.services.makima = {
    Unit = {
      Description = "Game controller remapper";
      After = [ "graphical-session.target" ];
      # Makima reads its files only at startup, and home-manager restarts a
      # service only when its unit changes, so the unit names the files.
      X-Restart-Triggers = lib.mapAttrsToList (_: file: "${file.source}")
        (lib.filterAttrs (name: _: lib.hasPrefix "makima/" name) config.xdg.configFile);
    };
    Service = {
      ExecStart = "${pkgs.makima}/bin/makima";
      # Makima exits without a session type, and the systemd user environment
      # of this X session has none.
      Environment = "XDG_SESSION_TYPE=x11";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  home.packages = [
    pkgs.lutris
    pkgs.bottles
    pkgs.heroic
    pkgs.wine
    # pkgs.tuxguitar

    inputs.nixpkgs-latest.legacyPackages.${pkgs.stdenv.hostPlatform.system}.opencode

    # The laptop's agent tunnel runs this under `ssh -tt`. Exiting 0 on TERM
    # ends the laptop service without its on-failure reconnect; a dropped
    # connection hangs up the terminal, which ends the read. The name must stay
    # within the 15 characters that `pkill -x` matches.
    (pkgs.writeShellApplication {
      name = "laptop-tunnel";
      text = ''
        trap 'exit 0' TERM
        read -r
      '';
    })
    (pkgs.writeShellApplication {
      name = "working-from-desktop";
      runtimeInputs = [ pkgs.procps ];
      text = ''
        if pkill -x laptop-tunnel; then
          echo "Agent tunnel stopped; desktop Git will use desktop 1Password."
        else
          echo "No laptop agent tunnel is running."
        fi
      '';
    })
  ];

  services.ollama = {
    enable = false;
    # Gemma 4 is broken on the Vulkan backend (garbled text, missing thinking); ROCm/HIP is the right path for RX 9070 XT.
    # If ROCm does not see the GPU, temporarily use ollama-vulkan with OLLAMA_VULKAN = "0" (CPU-only, correct output).
    package = inputs.nixpkgs-latest.legacyPackages.${pkgs.stdenv.hostPlatform.system}.ollama-rocm;
    environmentVariables = {
      OLLAMA_FLASH_ATTENTION = "1";
      OLLAMA_KV_CACHE_TYPE = "q8_0";
    };
  };

  programs.alacritty = {
    settings = {
      window = {
        padding = {
          x = 30;
          y = 30;
        };
      };

      font = { size = 14.0; };
    };
  };

  home.pointerCursor.size = 48;

  # TearFree is enabled at the X level (nixos/desktop.nix), so picom vSync
  # would conflict. xrender backend needed — glx/egl cause a black screen on RDNA 4.
  services.picom.backend = "xrender";
  services.picom.vSync = false;
}
