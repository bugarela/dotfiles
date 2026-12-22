# Herdr over Tailscale

## Security boundary

Herdr already uses SSH and can execute arbitrary commands as Gabriela. Forcing
`hc connect` would not provide a meaningful sandbox. This setup uses ordinary
OpenSSH, not Tailscale SSH. No Herdr TCP listener, router port forwarding,
Funnel, subnet router, or exit node is needed.

The **tailnet policy** is what restricts access: only the tagged laptop and
phone may reach the tagged desktop, only on TCP 22 (SSH) and TCP 7000–7009
(Studio servers). Reply traffic is allowed automatically.
Do not add `tailscale0` to NixOS's trusted interfaces. Existing LAN services and
firewall openings are unchanged.

## First-time setup

1. In the Tailscale admin console, replace the default allow-all access policy
   with [herdr-tailnet-policy.json](herdr-tailnet-policy.json).
   **Do this before connecting either machine.** Do not retain a wildcard ACL
   or grant: permissions are additive. This policy is for a dedicated tailnet;
   replacing an existing policy will remove other devices' access.
2. Confirm that the laptop's 1Password SSH agent offers the configured public
   key (the one already used for Git signing):
   ```sh
   SSH_AUTH_SOCK="$HOME/.1password/agent.sock" ssh-add -L
   ```
   If a different key is intended for desktop login, change
   `users.users.gabriela.openssh.authorizedKeys.keys` in `nixos/desktop.nix`
   before rebuilding. Private keys remain in 1Password.
3. Apply the dotfiles on **each** machine:
   ```sh
   # Desktop
   sudo nixos-rebuild switch --impure --flake .#desktop
   # Laptop
   sudo nixos-rebuild switch --impure --flake .#laptop
   ```
   `--impure` is needed by the existing Firefox/NUR configuration.
4. Authenticate each machine, initially blocking all incoming tailnet traffic:
   ```sh
   sudo tailscale up --shields-up
   ```
   Open the login URL on each machine. In the admin console, assign exactly
   one device `tag:herdr-laptop` and exactly one `tag:herdr-desktop`.
   Do not assign the laptop tag to other devices. Leave route/exit-node
   advertisements, Tailscale SSH, Serve and Funnel disabled.
5. On the **desktop only**, allow incoming traffic governed by the policy:
   ```sh
   sudo tailscale set --shields-up=false
   ```
   The laptop remains shields-up. Check the policy tests in the admin console.
6. On the laptop:
   ```sh
   tailscale status
   ssh herdr-desktop true
   ```
   `herdr-desktop` is an SSH alias for the desktop's MagicDNS name
   `gabriela-nixos`. If that name was renamed or suffixed in Tailscale, update
   `HostName` in `home-manager/laptop.nix`. MagicDNS must be enabled.
   Verify the first SSH host-key fingerprint against the desktop, not blindly.
   On the desktop, `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` shows it.

## Working remotely

On the **laptop**, with 1Password running and its SSH agent enabled:

```sh
working-from-laptop
systemctl --user status herdr-agent-forward

# Once: register the SSH alias in the laptop's Herdr.
hc machine add herdr-desktop --name desktop
```

Select that desktop machine in Herdr. If you already registered its LAN address,
this adds another entry; after verifying it, remove the old entry with
`hc machine rm <old-name>`. Do not use `--install`: both machines have hc via Nix.

Test a Git fetch from an **existing desktop Herdr terminal**. Approval should
appear in the laptop's 1Password, not the desktop's. An independent SSH check
from the laptop is:

```sh
ssh herdr-desktop 'ssh -T git@github.com'
```

GitHub's successful authentication greeting still exits with status 1.
`ssh-add -l` in an existing Herdr terminal is not a valid test: its old
environment can still point to the desktop agent. Git's OpenSSH client
uses the configured `IdentityAgent` instead.

When done, on either machine:

```sh
working-from-desktop
```

On the laptop, the service is stopped directly. On the desktop, the tunnel's
`laptop-tunnel` command is terminated, so the laptop's SSH session ends cleanly
and the service stops without reconnecting. The desktop's command is the one to
use when the laptop was left behind with the tunnel running.

The service is intentionally **not enabled at login**. It retries if the network
drops while started. The desktop must be rebuilt before the laptop, since the
tunnel fails without `laptop-tunnel` on the desktop. Inspect failures with:

```sh
journalctl --user -u herdr-agent-forward -n 50
```

## From the phone

The official Herdr app, linked from https://herdr.dev/mobile, reaches
herdr-core on the desktop through the same OpenSSH port as the laptop. Other
Android apps named "Herdr Mobile" target the Herdr TUI and its own bridge, and
they do not find herdr-core. The phone is tagged `tag:herdr-phone`, and the
policy gives that tag the same ports as the laptop. Tailscale SSH is kept
disabled, because it would take over port 22 on the desktop's Tailscale address
and the laptop would no longer reach OpenSSH.

1. The updated policy is uploaded to the admin console before the phone joins.
2. Tailscale is installed on the phone and signed in to this tailnet, and the
   phone is assigned `tag:herdr-phone` in the admin console.
3. The app's public key is added to
   `users.users.gabriela.openssh.authorizedKeys.keys` in `nixos/desktop.nix`,
   and the desktop is rebuilt. Password logins are refused by the desktop.
4. The desktop is added in the app as `gabriela@gabriela-nixos.taild5f8a0.ts.net`
   on port 22. The host key fingerprint shown on first connect is compared with
   the output of `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` on the
   desktop.
5. If the app offers to install herdr-core, the offer is declined, since Nix
   already provides it.

Git operations started from the phone use the desktop's 1Password, or the laptop
agent while its tunnel runs. If the phone is lost, its line is removed from
`authorizedKeys.keys` and the device is removed from the tailnet.

## Studio servers

Ports 7000–7009 on the desktop are opened to the tailnet for Studio servers, in
the tailnet policy and on `tailscale0` in the desktop's firewall. A server is
reached from the laptop or the phone at
`http://gabriela-nixos.taild5f8a0.ts.net:7000`. It must listen on all addresses
or on the desktop's Tailscale address, not only on `127.0.0.1`.

## Why a separate agent tunnel?

On Linux, Herdr intentionally does not inherit an SSH login's `SSH_AUTH_SOCK`
into its persistent systemd services. Ordinary `ForwardAgent yes` alone would
therefore not fix Git inside existing Herdr terminals.

The dedicated tunnel forwards the laptop's 1Password socket to
`/home/gabriela/.ssh/herdr-laptop-agent.sock` on the desktop. Desktop OpenSSH
prefers that socket when it accepts connections, otherwise the ordinary forwarded agent or
local 1Password. Jujutsu on the desktop uses Git's subprocess backend so it also
honors this SSH configuration.

A stale socket can remain after a disconnect. The desktop checks whether it
accepts connections, so a stale inode does not prevent fallback to local
1Password. Reconnecting replaces the stale inode. A laptop that sleeps or
loses its network is a different case, because the desktop's sshd keeps its
session and the socket keeps accepting connections. The desktop drops a client
that hasn't answered for 45 seconds, so the socket closes and fallback starts
within a minute. No socket cleanup or Herdr restart is required.
Local authentication still requires desktop 1Password to be unlocked.
`working-from-laptop` runs on the laptop, and `working-from-desktop` runs on
either machine; desktop agent selection follows automatically.

The tunnel runs `laptop-tunnel` on the desktop instead of `ssh -N`, because a
clean exit of the remote command is the only signal the desktop can send back.
It blocks reading the terminal that `ssh -tt` allocates, so a dropped connection
hangs the terminal up and ends it, and SIGTERM makes it exit 0. Any other exit
status, including that of a dropped connection, keeps the laptop's on-failure
reconnect.

**Trust:** while the tunnel is running, processes with your desktop UID (and
desktop root) can request signatures from the laptop agent, including outside
Herdr. Private keys are not copied; 1Password's approval/caching policy still
applies. Stop the tunnel when not needed. Commit signing on the desktop follows
the tunnel too, because `op-ssh-sign` would ask the desktop's 1Password, where
nobody sees the prompt. While the tunnel is up, Git and Jujutsu sign with
`ssh-keygen` through the laptop agent, and otherwise with `op-ssh-sign`.

## Validate the restriction

From the laptop, `ssh herdr-desktop true` and a running Studio server on ports
7000–7009 should be reachable, while direct connections to desktop ports 443
and 7010 over its Tailscale IP should fail. Another tailnet
device must not reach desktop port 22. Desktop-initiated connections to the
laptop are denied. Use the admin console's policy tests as well; a failed
connection alone might only mean no service was listening.

The tailnet policy in [herdr-tailnet-policy.json](herdr-tailnet-policy.json) has
been uploaded to the admin console; keep the two in sync if either changes.
These dotfile changes do not perform any system switch or Tailscale login.
