-- Base

-- Actions

-- Data

-- Hooks

-- for some fullscreen events, also for xcomposite in obs.
-- import XMonad.Hooks.FadeInactive

-- Layouts

-- Layouts modifiers

-- Prompt

import Control.Arrow (first)
import Control.Monad
import Data.Char (isSpace)
import Data.Map qualified as M
import Data.Maybe (isJust)
import Data.Monoid
import Data.Tree
import System.Exit (exitSuccess)
import System.IO (hPutStrLn)
import XMonad
import XMonad.Actions.CopyWindow (kill1, killAllOtherCopies)
import XMonad.Actions.CycleWS (WSType (..), moveTo, nextScreen, prevScreen, shiftTo)
import XMonad.Actions.GridSelect
import XMonad.Actions.MouseResize
-- Utilities

import XMonad.Actions.Navigation2D
import XMonad.Actions.Promote
import XMonad.Actions.RotSlaves (rotAllDown, rotSlavesDown)
import XMonad.Actions.Search qualified as S
import XMonad.Actions.SpawnOn
import XMonad.Actions.TreeSelect qualified as TS
import XMonad.Actions.UpdatePointer (updatePointer)
import XMonad.Actions.WindowGo (runOrRaise)
import XMonad.Actions.WithAll (killAll, sinkAll)
import XMonad.Hooks.DynamicLog (PP (..), dynamicLogWithPP, shorten, wrap, xmobarColor, xmobarPP)
import XMonad.Hooks.EwmhDesktops
import XMonad.Hooks.ManageDocks (ToggleStruts (..), avoidStruts, docksEventHook, manageDocks)
import XMonad.Hooks.ManageHelpers (doCenterFloat, doFullFloat, doRectFloat, isFullscreen)
import XMonad.Hooks.ServerMode
import XMonad.Hooks.SetWMName
import XMonad.Hooks.WorkspaceHistory
import XMonad.Hooks.InsertPosition
import XMonad.Layout.Fullscreen
import XMonad.Layout.Gaps
import XMonad.Layout.GridVariants (Grid (Grid))
import XMonad.Layout.IndependentScreens
import XMonad.Layout.LayoutModifier
import XMonad.Layout.LimitWindows (decreaseLimit, increaseLimit, limitWindows)
import XMonad.Layout.Magnifier
import XMonad.Layout.MultiToggle (EOT (EOT), mkToggle, single, (??))
import XMonad.Layout.MultiToggle qualified as MT (Toggle (..))
import XMonad.Layout.MultiToggle.Instances (StdTransformers (MIRROR, NBFULL, NOBORDERS))
import XMonad.Layout.NoBorders
import XMonad.Layout.Renamed (Rename (Replace), renamed)
import XMonad.Layout.ResizableTile
import XMonad.Layout.ShowWName
import XMonad.Layout.SimplestFloat
import XMonad.Layout.Spacing
import XMonad.Layout.Spiral
import XMonad.Layout.Tabbed
import XMonad.Layout.ThreeColumns
import XMonad.Layout.ToggleLayouts qualified as T (ToggleLayout (Toggle), toggleLayouts)
import XMonad.Layout.WindowArranger (WindowArrangerMsg (..), windowArrange)
import XMonad.Prompt
import XMonad.Prompt.FuzzyMatch
import XMonad.Prompt.Input
import XMonad.Prompt.Man
import XMonad.Prompt.Pass
import XMonad.Prompt.Shell (shellPrompt)
import XMonad.Prompt.Ssh
import XMonad.Prompt.XMonad
import XMonad.StackSet qualified as W
import XMonad.Util.EZConfig (additionalKeys, additionalKeysP)
import XMonad.Util.NamedScratchpad
import XMonad.Util.Run (runProcessWithInput, safeSpawn, spawnPipe)
import XMonad.Util.SpawnOnce

myFont :: String
myFont = "xft:Roboto Mono:bold:size=9:antialias=true:hinting=true"

myModMask :: KeyMask
myModMask = mod4Mask -- Sets modkey to super/windows key

myTerminal :: String
myTerminal = "alacritty" -- Sets default terminal
-- myTerminal = "emacsclient -c -e '(multi-term)'"

myBrowser :: String
myBrowser = "vivaldi " -- Sets qutebrowser as browser for tree select
-- myBrowser = myTerminal ++ " -e lynx " -- Sets lynx as browser for tree select

myEditor :: String
myEditor = "emacsclient -c -a emacs " -- Sets emacs as editor for tree select
-- myEditor = myTerminal ++ " -e vim "    -- Sets vim as editor for tree select

myBorderWidth :: Dimension
myBorderWidth = 0 -- Sets border width for windows

myGaps :: Integer
myGaps = 5

myNormColor :: String
myNormColor = "#967fc9" -- Border color of normal windows

myFocusColor :: String
myFocusColor = "#af7fc9" -- Border color of focused windows

altMask :: KeyMask
altMask = mod1Mask -- Setting this for use in xprompts

windowCount :: X (Maybe String)
windowCount = gets $ Just . show . length . W.integrate' . W.stack . W.workspace . W.current . windowset

myStartupHook :: X ()
myStartupHook = do
  spawnOnce "sh /home/gabriela/.screenlayout/paradise.sh && bash /home/gabriela/dotfiles/home-manager/programs/xmonad/init-polybar.sh"
  spawnOnce "nitrogen --restore &"
  spawnOnce "volumeicon &"
  spawnOnce "trayer --edge bottom --align right --widthtype request --padding 6 --SetDockType true --SetPartialStrut true --expand true --monitor 0 --transparent true --alpha 0 --tint 0x0c0c0c  --height 16 &"
  spawnOnce "emacs &"
  spawnOnce "dunst &"
  spawnOnce "1password &"
  spawnOnce "setxkbmap -layout us -variant altgr-intl -option caps:swapescape &"
  setWMName "LG3D"
  spawnOnce "google-chrome-stable"
  spawnOnce "slack"
  spawnOnce "flameshot"
  spawnOnce "xsetroot -cursor_name left_ptr"
  spawnOnce "gromit-mpx &"
  spawnOnce "xset r rate 200 30"
  spawnOnce "xset s 1800 1800"
  spawnOnce "xset dpms 1800 1800 1800"
  spawnOnce "nm-applet"
  spawnOnce "amixer -D default"
  spawnOnce "note-taker-gui &"

myColorizer :: Window -> Bool -> X (String, String)
myColorizer =
  colorRangeFromClassName
    (0x28, 0x2c, 0x34) -- lowest inactive bg
    (0x28, 0x2c, 0x34) -- highest inactive bg
    (0xc7, 0x92, 0xea) -- active bg
    (0xc0, 0xa7, 0x9a) -- inactive fg
    (0x28, 0x2c, 0x34) -- active fg

dtXPConfig :: XPConfig
dtXPConfig =
  def
    { font = myFont,
      bgColor = "#282c34",
      fgColor = "#bbc2cf",
      bgHLight = "#c792ea",
      fgHLight = "#000000",
      borderColor = "#af7fc9",
      promptBorderWidth = 0,
      promptKeymap = dtXPKeymap,
      position = Top,
      -- , position            = CenteredAt { xpCenterY = 0.3, xpWidth = 0.3 }
      height = 20,
      historySize = 256,
      historyFilter = id,
      defaultText = [],
      autoComplete = Just 100000, -- set Just 100000 for .1 sec
      showCompletionOnTab = False,
      -- , searchPredicate     = isPrefixOf
      searchPredicate = fuzzyMatch,
      alwaysHighlight = True,
      maxComplRows = Just 1 -- set to Just 5 for 5 rows
    }

-- The same config above minus the autocomplete feature which is annoying
-- on certain Xprompts, like the search engine prompts.
dtXPConfig' :: XPConfig
dtXPConfig' =
  dtXPConfig
    { autoComplete = Nothing
    }

-- A list of all of the standard Xmonad prompts and a key press assigned to them.
-- These are used in conjunction with keybinding I set later in the config.
promptList :: [(String, XPConfig -> X ())]
promptList =
  [ ("m", manPrompt), -- manpages prompt
    ("p", passPrompt), -- get passwords (requires 'pass')
    ("g", passGeneratePrompt), -- generate passwords (requires 'pass')
    ("r", passRemovePrompt), -- remove passwords (requires 'pass')
    ("s", sshPrompt), -- ssh prompt
    ("x", xmonadPrompt) -- xmonad prompt
  ]

-- Same as the above list except this is for my custom prompts.
promptList' :: [(String, XPConfig -> String -> X (), String)]
promptList' =
  [ ("c", calcPrompt, "qalc") -- requires qalculate-gtk
  ]

calcPrompt c ans =
  inputPrompt c (trim ans) ?+ \input ->
    liftIO (runProcessWithInput "qalc" [input] "") >>= calcPrompt c
  where
    trim = f . f
      where
        f = reverse . dropWhile isSpace

dtXPKeymap :: M.Map (KeyMask, KeySym) (XP ())
dtXPKeymap =
  M.fromList $
    map
      (first $ (,) controlMask) -- control + <key>
      [ (xK_z, killBefore), -- kill line backwards
        (xK_k, killAfter), -- kill line forwards
        (xK_a, startOfLine), -- move to the beginning of the line
        (xK_e, endOfLine), -- move to the end of the line
        (xK_m, deleteString Next), -- delete a character foward
        (xK_b, moveCursor Prev), -- move cursor forward
        (xK_f, moveCursor Next), -- move cursor backward
        (xK_BackSpace, killWord Prev), -- kill the previous word
        (xK_y, pasteString), -- paste a string
        (xK_g, quit), -- quit out of prompt
        (xK_bracketleft, quit)
      ]
      ++ map
        (first $ (,) altMask) -- meta key + <key>
        [ (xK_BackSpace, killWord Prev), -- kill the prev word
          (xK_f, moveWord Next), -- move a word forward
          (xK_b, moveWord Prev), -- move a word backward
          (xK_d, killWord Next), -- kill the next word
          (xK_n, moveHistory W.focusUp'), -- move up thru history
          (xK_p, moveHistory W.focusDown') -- move down thru history
        ]
      ++ map
        (first $ (,) 0) -- <key>
        [ (xK_Return, setSuccess True >> setDone True),
          (xK_KP_Enter, setSuccess True >> setDone True),
          (xK_BackSpace, deleteString Prev),
          (xK_Delete, deleteString Next),
          (xK_Left, moveCursor Prev),
          (xK_Right, moveCursor Next),
          (xK_Home, startOfLine),
          (xK_End, endOfLine),
          (xK_Down, moveHistory W.focusUp'),
          (xK_Up, moveHistory W.focusDown'),
          (xK_Escape, quit)
        ]

archwiki, ebay, news, reddit, urban :: S.SearchEngine
archwiki = S.searchEngine "archwiki" "https://wiki.archlinux.org/index.php?search="
ebay = S.searchEngine "ebay" "https://www.ebay.com/sch/i.html?_nkw="
news = S.searchEngine "news" "https://news.google.com/search?q="
reddit = S.searchEngine "reddit" "https://www.reddit.com/search/?q="
urban = S.searchEngine "urban" "https://www.urbandictionary.com/define.php?term="

-- This is the list of search engines that I want to use. Some are from
-- XMonad.Actions.Search, and some are the ones that I added above.
searchList :: [(String, S.SearchEngine)]
searchList =
  [ ("a", archwiki),
    ("d", S.duckduckgo),
    ("e", ebay),
    ("g", S.google),
    ("h", S.hoogle),
    ("i", S.images),
    ("n", news),
    ("r", reddit),
    ("s", S.stackage),
    ("t", S.thesaurus),
    ("v", S.vocabulary),
    ("b", S.wayback),
    ("u", urban),
    ("w", S.wikipedia),
    ("y", S.youtube),
    ("z", S.amazon)
  ]

myScratchPads :: [NamedScratchpad]
myScratchPads =
  [ NS "terminal" spawnTerm findTerm manageScratch,
    NS "spotify" spawnSpotify findSpotify manageScratch,
    NS "telegram" spawnTelegram findTelegram manageScratch,
    NS "discord" spawnDiscord findDiscord manageScratch,
    NS "mega" spawnMega findMega manageScratch,
    NS "side-terminal" spawnSideTerm findSideTerm (insertPosition Below Newer <> nonFloating),
    NS "claude-usage" spawnClaudeUsage findClaudeUsage (manageHalf 0.05),
    NS "chatgpt-usage" spawnChatGPTUsage findChatGPTUsage (manageHalf 0.505),
    NS "notetaker" spawnNoteTaker findNoteTaker manageScratch
  ]
  where
    manageScratch = customFloating $ W.RationalRect l t w h
      where
        h = 0.9
        w = 0.9
        t = 0.95 - h
        l = 0.95 - w
    -- Half-width version of manageScratch, so two usage pages fit side by side
    manageHalf l = customFloating $ W.RationalRect l 0.05 0.445 0.9
    spawnTerm = myTerminal ++ " -t scratch"
    findTerm = title =? "scratch"
    spawnSideTerm = myTerminal ++ " -t sidescratch"
    findSideTerm = title =? "sidescratch"
    spawnSpotify = "spotify"
    findSpotify = className =? "Spotify"
    spawnTelegram = "telegram-desktop"
    findTelegram = className =? "TelegramDesktop"
    spawnDiscord = "discord"
    findDiscord = className =? "discord"
    spawnMega = "megasync"
    findMega = className =? "MEGAsync"
    spawnClaudeUsage = "google-chrome --app=https://claude.ai/settings/usage"
    findClaudeUsage = resource =? "claude.ai__settings_usage"
    spawnChatGPTUsage = "google-chrome --app='https://chatgpt.com/settings/usage?tab=overview'"
    findChatGPTUsage = resource =? "chatgpt.com__settings_usage"
    spawnNoteTaker = "note-taker-gui"
    findNoteTaker = title =? "Gabriela's note taker"

mySpacing :: Integer -> l a -> XMonad.Layout.LayoutModifier.ModifiedLayout Spacing l a
mySpacing i = spacingRaw False (Border i i i i) True (Border i i i i) True

-- Below is a variation of the above except no borders are applied
-- if fewer than two windows. So a single window has no gaps.
mySpacing' :: Integer -> l a -> XMonad.Layout.LayoutModifier.ModifiedLayout Spacing l a
mySpacing' i = spacingRaw True (Border i i i i) True (Border i i i i) True

projectorSpacing :: l a -> XMonad.Layout.LayoutModifier.ModifiedLayout Spacing l a
projectorSpacing = spacingRaw False (Border 50 50 40 40) True (Border 50 50 40 40) True
-- Defining a bunch of layouts, many that I don't use.
tall =
  renamed [Replace "tall"] $
    limitWindows 12 $
      mySpacing myGaps $
        ResizableTall 1 (3 / 100) (1 / 2) []

monocle =
  renamed [Replace "monocle"] $
    limitWindows 20 Full

floats =
  renamed [Replace "floats"] $
    limitWindows 20 simplestFloat

grid =
  renamed [Replace "grid"] $
    limitWindows 12 $
      mySpacing myGaps $
        mkToggle (single MIRROR) $
          Grid (16 / 10)

gridGaps =
  renamed [Replace "gridGaps"] $
    limitWindows 12 $
      projectorSpacing $
        mkToggle (single MIRROR) $
          Grid (16 / 10)

spirals =
  renamed [Replace "spirals"] $
    mySpacing' myGaps $
      spiral (6 / 7)

threeCol =
  renamed [Replace "threeCol"] $
    limitWindows 7 $
      mySpacing' myGaps $
        ThreeCol 1 (3 / 100) (1 / 2)

threeRow =
  renamed [Replace "threeRow"] $
    limitWindows 7 $
      mySpacing' myGaps
      -- Mirror takes a layout and rotates it by 90 degrees.
      -- So we are applying Mirror to the ThreeCol layout.
      $
        Mirror $
          ThreeCol 1 (3 / 100) (1 / 2)

-- Theme for showWName which prints current workspace when you change workspaces.
myShowWNameTheme :: SWNConfig
myShowWNameTheme =
  def
    { swn_font = "xft:Sans:bold:size=60",
      swn_fade = 1.0,
      swn_bgcolor = "#000000",
      swn_color = "#FFFFFF"
    }

-- Authentication must not be buried by floating scratchpads or startup apps.
-- Match the actual (lowercase) 1Password WM_CLASS, as well as older versions.
is1Password :: Query Bool
is1Password = className =? "1password" <||> className =? "1Password"

isSystemAuthPrompt :: Query Bool
isSystemAuthPrompt =
  className =? "Gcr-prompter"
    <||> className =? "Gnome-keyring-prompt"
    <||> className =? "Polkit-gnome-authentication-agent-1"

-- Inspected the SSH authorization popup: its title is exactly "1Password",
-- with NORMAL window type and no transient parent. "Lock Screen — 1Password"
-- is the regular app window; it must stay tiled even while locked.
is1PasswordPrompt :: Query Bool
is1PasswordPrompt =
  is1Password <&&>
    (title =? "1Password"
      <||> title =? "Unlock 1Password"
      <||> title =? "Quick Access — 1Password")

isAuthPrompt :: Query Bool
isAuthPrompt = isSystemAuthPrompt <||> is1PasswordPrompt

-- Restack in explicit priority order: ordinary windows < 1Password prompts
-- < system authentication. Never promote the regular 1Password window just
-- because it is floating, and never change keyboard focus here.
raiseAuthPrompts :: X ()
raiseAuthPrompts = do
  ws <- gets windowset
  let visibleWindows = concatMap (W.integrate' . W.stack . W.workspace)
        (W.current ws : W.visible ws)
      raiseMatching query = forM_ visibleWindows $ \w -> do
        matches <- runQuery query w
        when matches $ withDisplay $ \d -> io $ raiseWindow d w
  raiseMatching is1PasswordPrompt
  raiseMatching isSystemAuthPrompt

myManageHook :: XMonad.Query (Data.Monoid.Endo WindowSet)
myManageHook =
  composeAll
    [ className =? "Slack" --> doShift (myWorkspaces !! 4),
      (className =? "firefox" <&&> resource =? "Dialog") --> doFloat, -- Float Firefox Dialog
      title =? "Gabriela's note taker" --> doShift "NSP", -- Born hidden on scratchpad ws; M-C-n toggles it
      -- Doom's org-capture frame, e.g. a voice note: a bit smaller than the scratchpads
      title =? "doom-capture" --> doRectFloat (W.RationalRect 0.1 0.1 0.8 0.8),
      isAuthPrompt --> (doCenterFloat <+> insertPosition Above Newer)
    ]
    <+> insertPosition Below Newer <> namedScratchpadManageHook myScratchPads

-- The layout hook
myLayoutHook =
  avoidStruts $
    mouseResize $
      windowArrange $
        T.toggleLayouts floats $
          mkToggle (NBFULL ?? NOBORDERS ?? EOT) myDefaultLayout
  where
    -- I've commented out the layouts I don't use.
    myDefaultLayout =
      grid
        ||| gridGaps

-- \||| tall
-- \||| noBorders monocle
-- \||| floats
-- \||| noBorders tabs
-- \||| spirals
-- \||| threeCol
-- \||| threeRow

xmobarEscape :: String -> String
xmobarEscape = concatMap doubleLts
  where
    doubleLts '<' = "<<"
    doubleLts x = [x]

myWorkspaces = ["www", "vid", "fm", "dev", "chat", "sys", "bg", "code", "misc"]
moveToWorkspace :: String -> Int -> X ()
moveToWorkspace appName workspace = do
  ws <- gets windowset
  let allWindows = W.allWindows ws  -- Get all windows
  forM_ allWindows $ \w -> do
    className <- runQuery className w
    when (className == appName) $
      windows (W.shiftWin (myWorkspaces !! workspace) w)

moveToNSP :: String -> X ()
moveToNSP appName = do
  ws <- gets windowset
  forM_ (W.allWindows ws) $ \w -> do
    cn <- runQuery className w
    when (cn == appName) $
      windows (W.shiftWin "NSP" w)

moveStuff :: X ()
moveStuff = do
  moveToWorkspace "Slack" 4
  moveToWorkspace "firefox" 0
  moveToWorkspace "google-chrome-stable" 0
  moveToWorkspace "Emacs" 7
  moveToWorkspace "1Password" 8
  moveToNSP "MEGAsync"
  spawn "/home/gabriela/dotfiles/home-manager/programs/xmonad/init-polybar.sh"
  spawn "xmonad --restart"

-- Toggled layouts (M-<Space>, M-G, ...) and WindowArranger state are stored per
-- workspace and survive a restart, so a workspace can get stuck in "everything I
-- open here is floating/odd-sized" with no way back. This puts one workspace back
-- to a known state: default layout, no arranged geometry, nothing floating.
resetWorkspace :: X ()
resetWorkspace = do
  sendMessage DeArrange
  asks config >>= setLayout . layoutHook
  sinkAll

myKeysP :: [(String, X ())]
myKeysP =
  -- Xmonad
  [ ("M-C-r", spawn "xmonad --recompile"), -- Recompiles xmonad
    ("M-S-r", spawn "xmonad --restart"), -- Restarts xmonad
    ("M-S-e", io exitSuccess), -- Quits xmonad

    -- Open my preferred terminal
    ("M-<Return>", spawn (myTerminal)),
    -- Run Prompt
    ("M-d", spawn "rofi -show drun -font \"Iosevka Fixed SS12 16\""),
    ("M-e", spawn "rofimoji --action type --selector-args=\"-font 'Iosevka Fixed SS12 18'\""),
    ("M-p", spawn "rofi-pass -font \"Iosevka Fixed SS12 12\""),
    ("M-S-l", spawn "loginctl lock-session"),
    -- Voice note into today's daily note. Wispr Flow ignores Caps Lock while
    -- Shift is held, so Caps Lock alone then dictates into the frame.
    ("S-<Caps_Lock>", spawn "emacsclient --eval '(my/voice-note)'"),
    -- The game controller as a desktop remote; turn it off before playing.
    ("M-C-g", spawn "if systemctl --user is-active --quiet makima; then systemctl --user stop makima && notify-send Controller 'Desktop bindings off'; else systemctl --user start makima && notify-send Controller 'Desktop bindings on'; fi"),
    -- , ("M-d", spawn "dmenu_run -i -nf '#BBBBBB' -nb '#0c0c0c' -sb '#2f1e2e' -sf '#EEEEEE' -fn 'monospace-10' -p 'run:'")
    -- , ("M-d", shellPrompt dtXPConfig)   -- Shell Prompt

    -- Windows
    ("M-S-q", kill1), -- Kill the currently focused client
    ("M-S-a", killAll), -- Kill all windows on current workspace

    -- Floating windows
    -- , ("M-f", sendMessage (T.Toggle "monocle"))       -- Toggles my 'monocle' layout
    ("M-<Space>", sendMessage (T.Toggle "floats")), -- Toggles my 'floats' layout
    ("M-G", sendMessage (T.Toggle "grid")), -- Toggles my 'floats' layout
    ("M-S-G", sendMessage (T.Toggle "gridGaps")), -- Toggles my 'big gaps' layout
    ("M-<Delete>", withFocused $ windows . W.sink), -- Push floating window back to tile
    ("M-S-<Delete>", sinkAll), -- Push ALL floating windows to tile
    ("M-S-<Space>", resetWorkspace), -- Un-stick a workspace: default layout, nothing floating/arranged

    -- Windows navigation
    ("M-m", windows W.focusMaster), -- Move focus to the master window
    ("M-k", windowGo U False), -- Move focus to the next window
    ("M-j", windowGo D False), -- Move focus to the next window
    ("M-h", windowGo L False), -- Move focus to the next window
    ("M-l", windowGo R False), -- Move focus to the next window
    -- , ("M-S-m", windows W.swapMaster)    -- Swap the focused window and the master window
    ("M-S-j", windows W.swapDown), -- Swap focused window with next window
    ("M-S-k", windows W.swapUp), -- Swap focused window with prev window
    ("M-<Backspace>", promote), -- Moves focused window to master, others maintain order
    ("M1-S-<Tab>", rotSlavesDown), -- Rotate all windows except master and keep focus in place
    ("M1-C-<Tab>", rotAllDown), -- Rotate all the windows in the current stack
    -- , ("M-S-s", windows copyToAll)
    ("M-C-s", killAllOtherCopies),
    -- Layouts
    ("M-<Tab>", sendMessage NextLayout), -- Switch to next layout
    ("M-S-<Tab>", moveStuff),
    ("M-C-M1-<Up>", sendMessage Arrange),
    ("M-C-M1-<Down>", sendMessage DeArrange),
    ("M-f", sendMessage (MT.Toggle NBFULL) >> sendMessage ToggleStruts), -- Toggles noborder/full
    ("M-S-f", sendMessage ToggleStruts), -- Toggles struts
    ("M-S-n", sendMessage $ MT.Toggle NOBORDERS), -- Toggles noborder
    ("M-<KP_Multiply>", sendMessage (IncMasterN 1)), -- Increase number of clients in master pane
    ("M-<KP_Divide>", sendMessage (IncMasterN (-1))), -- Decrease number of clients in master pane
    ("M-S-<KP_Multiply>", increaseLimit), -- Increase number of windows
    ("M-S-<KP_Divide>", decreaseLimit), -- Decrease number of windows

    -- , ("M-h", sendMessage Shrink)                       -- Shrink horiz window width
    -- , ("M-l", sendMessage Expand)                       -- Expand horiz window width
    ("M-C-j", sendMessage MirrorShrink), -- Shrink vert window width
    ("M-C-k", sendMessage MirrorExpand), -- Exoand vert window width

    -- Workspaces
    ("M-.", nextScreen), -- Switch focus to next monitor
    ("M-,", prevScreen), -- Switch focus to prev monitor
    ("M-S-<KP_Add>", shiftTo Next nonNSP >> moveTo Next nonNSP), -- Shifts focused window to next ws
    ("M-S-<KP_Subtract>", shiftTo Prev nonNSP >> moveTo Prev nonNSP), -- Shifts focused window to prev ws

    -- Scratchpads
    ("M-C-<Return>", namedScratchpadAction myScratchPads "terminal"),
    ("M-C-c", namedScratchpadAction myScratchPads "spotify"),
    ("M-C-t", namedScratchpadAction myScratchPads "telegram"),
    ("M-C-d", namedScratchpadAction myScratchPads "discord"),
    ("M-S-m", namedScratchpadAction myScratchPads "mega"),
    ("M-;", namedScratchpadAction myScratchPads "side-terminal" >> windows W.swapDown),
    ("M-C-u", namedScratchpadAction myScratchPads "claude-usage" >> namedScratchpadAction myScratchPads "chatgpt-usage"),
    ("M-C-n", namedScratchpadAction myScratchPads "notetaker"),

    -- Apps
    ("M-u", spawn "pavucontrol"),
    ("<XF86Tools>", spawn "pavucontrol"),
    -- Screenshots. Keep all Print bindings on Flameshot; the old scrot/scrotd
    -- bindings either shadowed this key or referenced commands that are not
    -- installed, making the Print key appear broken.
    ("<Print>", spawn "flameshot gui"),
    ("S-<Print>", spawn "flameshot full -c"),
    ("C-<Print>", spawn "flameshot full -p ~/Pictures"),
    ("M-S-s", spawn "flameshot gui"),
    ("M-S-p", spawn "killall picom"),
    -- Emacs (CTRL-e followed by a key)
    ("C-e e", spawn "emacsclient -c -a 'emacs'"), -- start emacs
    ("C-e b", spawn "emacsclient -c -a 'emacs' --eval '(ibuffer)'"), -- list emacs buffers
    ("C-e d", spawn "emacsclient -c -a 'emacs' --eval '(dired nil)'"), -- dired emacs file manager
    ("C-e i", spawn "emacsclient -c -a 'emacs' --eval '(erc)'"), -- erc emacs irc client
    ("C-e m", spawn "emacsclient -c -a 'emacs' --eval '(mu4e)'"), -- mu4e emacs email client
    ("C-e n", spawn "emacsclient -c -a 'emacs' --eval '(elfeed)'"), -- elfeed emacs rss client
    ("C-e s", spawn "emacsclient -c -a 'emacs' --eval '(eshell)'"), -- eshell within emacs
    ("C-e t", spawn "emacsclient -c -a 'emacs' --eval '(mastodon)'"), -- mastodon within emacs
    ("C-e v", spawn "emacsclient -c -a 'emacs' --eval '(+vterm/here nil)'"), -- vterm within emacs
    -- emms is an emacs audio player. I set it to auto start playing in a specific directory.
    ("C-e a", spawn "emacsclient -c -a 'emacs' --eval '(emms)' --eval '(emms-play-directory-tree \"~/Music/Non-Classical/70s-80s/\")'"),
    -- Multimedia Keys
    ("<XF86AudioPlay>", spawn "cmus toggle"),
    ("<XF86AudioPrev>", spawn "cmus prev"),
    ("<XF86AudioNext>", spawn "cmus next"),
    ("<XF86AudioMute>", spawn "amixer set Master toggle"), -- Bug prevents it from toggling correctly in 12.04.
    ("<XF86AudioLowerVolume>", spawn "amixer set Master 5%- unmute"),
    ("<XF86AudioRaiseVolume>", spawn "amixer set Master 5%+ unmute"),
    ("<XF86HomePage>", spawn "vivaldi"),
    ("<XF86Search>", safeSpawn "vivaldi" ["https://www.google.com/"]),
    ("<XF86Mail>", runOrRaise "geary" (resource =? "thunderbird")),
    ("<XF86Calculator>", runOrRaise "gcalctool" (resource =? "gcalctool")),
    ("<XF86Eject>", spawn "toggleeject")
  ]
    -- Appending search engine prompts to keybindings list.
    -- Look at "search engines" section of this config for values for "k".
    ++ [("M-s " ++ k, S.promptSearch dtXPConfig' f) | (k, f) <- searchList]
    ++ [("M-C-s " ++ k, S.selectSearch f) | (k, f) <- searchList]
  where
    -- Appending some extra xprompts to keybindings list.
    -- Look at "xprompt settings" section this of config for values for "k".
    -- The following lines are needed for named scratchpads.
    nonNSP = WSIs (return (\ws -> W.tag ws /= "nsp"))
    nonEmptyNonNSP = WSIs (return (\ws -> isJust (W.stack ws) && W.tag ws /= "nsp"))

main :: IO ()
main = do
  -- Launching three instances of xmobar on their monitors.
  -- xmproc0 <- spawnPipe "xmobar -x 0 /home/gabriela/.config/xmobar/xmobarrc1"
  -- xmproc1 <- spawnPipe "xmobar -x 1 /home/gabriela/.config/xmobar/xmobarrc1"
  -- xmproc2 <- spawnPipe "xmobar -x 2 /home/gabriela/.config/xmobar/xmobarrc"
  -- the xmonad, ya know...what the WM is named after!
  xmonad $
    fullscreenSupport $
      withNavigation2DConfig def $
        ewmh
          def
            { manageHook = (isFullscreen --> doFullFloat) <+> myManageHook <+> manageDocks,
              -- Run xmonad commands from command line with "xmonadctl command". Commands include:
              -- shrink, expand, next-layout, default-layout, restart-wm, xterm, kill, refresh, run,
              -- focus-up, focus-down, swap-up, swap-down, swap-master, sink, quit-wm. You can run
              -- "xmonadctl 0" to generate full list of commands written to ~/.xsession-errors.
              handleEventHook =
                serverModeEventHookCmd
                  <+> serverModeEventHook
                  <+> serverModeEventHookF "XMONAD_PRINT" (io . putStrLn),
              modMask = myModMask,
              terminal = myTerminal,
              startupHook = myStartupHook,
              layoutHook = myLayoutHook,
              workspaces = myWorkspaces,
              borderWidth = myBorderWidth,
              normalBorderColor = myNormColor,
              focusedBorderColor = myFocusColor,
              -- Wispr Flow shows its dictation bar on the monitor with the pointer,
              -- so the pointer moves onto the focused window when it is outside it.
              logHook = workspaceHistoryHook >> raiseAuthPrompts >> updatePointer (0.5, 0.5) (1, 1)
            }
          `additionalKeysP` myKeysP
