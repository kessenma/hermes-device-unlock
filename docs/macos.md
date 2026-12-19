# macOS: notes and pitfalls

`computer_use`-style agents need an unlocked console session. When the Mac is locked, screenshots show the lock screen and input goes to it. A GUI app that isn't already running can't start at all.

## Checking the state (no side effects)

```zsh
pmset -g | egrep 'sleep|womp'           # sleep 0 = Mac stays awake; displaysleep N = display off after N min
sysadminctl -screenLock status          # "delay is N seconds", or off (prints on stderr)
fdesetup status                         # FileVault on = no auto-login after a reboot
stat -f%Su /dev/console                 # root = nobody logged in (login window)
ioreg -n Root -d1 | grep -Eq '"CGSSessionScreenIsLocked" ?= ?Yes' && echo locked
caffeinate -u -t 2                      # wakes the display; never unlocks
```

The stock `/usr/bin/python3` has no `Quartz` module, so `hermes-screen` checks the lock with `ioreg`.

## How the unlock works

macOS ignores most synthetic keystrokes on the lock screen, but its own Screen Sharing service accepts them. `hermes-screen` connects to `localhost:5900` with [macvnc](https://github.com/bouk/macvnc), signs in with your account (Apple's security type 30), types the password at the lock screen, and holds the session open. When the session ends, macOS locks again.

Generic VNC clients such as vncdotool connect, but macOS ignores their input. macvnc works because it sends Apple's `SetMode(control)` message and waits out screensharingd's 2-second key-down guard.

## Rules the script follows

- **It wakes the display first.** On macOS 27.x the lock screen can reject the correct password when no display is active ([Sill #298](https://github.com/Saffsanity/sill/issues/298)). Screen Sharing input still works in that state.
- **It types only when `ioreg` says locked, and checks again just before typing.** macvnc's `password` action types into whatever has focus.
- **It sends a throwaway Backspace and clears the field before typing.** The first key at the lock screen only focuses the password field and gets dropped. Without the extra key, one character of a correct password went missing. The field can also still hold text from an earlier try.
- **It never retries a failed unlock.** Repeated wrong passwords throttle the account.
- **It holds the VNC session for the task** (`--session`, `--idle-timeout`) and keeps the display awake with `caffeinate -d` while unlocked. Otherwise display sleep would lock it again.
- **The password is never an argument or a file.** It's read from the Keychain into a variable, passed through `MACVNC_PASSWORD`, then unset.

When an unlock fails, run `hermes-screen doctor` and see [troubleshooting.md](troubleshooting.md).

## Screen Sharing on localhost only

The `VNCOnlyLocalConnections` preference doesn't stop the daemon listening on every interface. `hermes-screen-firewall` adds a pf anchor (`com.apple/250.HermesScreenSharing`, loaded by the stock `anchor "com.apple/*"` in `/etc/pf.conf`) that lets port 5900 in only on `lo0`. A LaunchDaemon reloads the anchor at boot.

## Other approaches

| Approach | Notes |
|---|---|
| Never lock on idle: `sysadminctl -screenLock off -password -` | Simplest, and what most build farms do. Anyone at the keyboard gets in. Still locks on a manual lock and after a reboot. |
| Phone-approved unlock ([MacRemoteUnlock](https://github.com/dongyuwei/MacRemoteUnlock), a BLEUnlock fork) | A Tailscale-only menu-bar app that types the password from the Keychain. Small project, so review it first. |
| Authorization plug-in (Codex "Locked use"; planned in [cua-driver #1745](https://github.com/trycua/cua/issues/1745)) | Rewrites `system.login.screensaver`. There are reported lockouts where only a power-cycle recovers ([codex #31394](https://github.com/openai/codex/issues/31394)). |
| FileVault after a reboot | macOS 26+ on Apple Silicon can unlock FileVault over SSH at the startup screen (`man apple_ssh_and_filevault`; [fv-ssh-unlock](https://github.com/shoon/fv-ssh-unlock)). Tailscale isn't running before login, so it has to come from the LAN. |
