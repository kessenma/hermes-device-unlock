# hermes-device-unlock

Small zsh scripts that let an AI agent wake and unlock a Mac and a USB-attached Android phone, do its work, and lock them again. Your password and PIN stay in the macOS Keychain.

I built this for [Hermes Agent](https://github.com/NousResearch/hermes-agent) on a Mac mini at home, but the scripts are plain shell, so any agent that can run a command can use them.

## What's here

| | |
|---|---|
| `bin/hermes-screen` | Mac: `status`, `unlock`, `done`, `doctor`, plus `login` and `preboot` for getting back in after a crash. Unlocks through the Mac's own Screen Sharing on localhost. |
| `bin/hermes-screen-firewall` | Keeps Screen Sharing reachable from this Mac only (pf rule + LaunchDaemon). |
| `bin/hermes-android` | Android: `status`, `unlock`, `done`. Enters the PIN over adb and keeps the screen on only during a task. |
| `skill/device-unlock` | A Hermes skill that tells the agent when and how to use them. |
| `docs/` | Notes on how it works, what went wrong along the way, and [troubleshooting](docs/troubleshooting.md). |

## Install

```zsh
git clone https://github.com/kessenma/hermes-device-unlock ~/ws/hermes-device-unlock
cd ~/ws/hermes-device-unlock && ./install.sh --skill
```

This links the scripts into `~/bin` and installs [macvnc](https://github.com/bouk/macvnc) at a reviewed commit with `uv`.

### Mac setup

1. **System Settings → General → Sharing → Screen Sharing** on. Under ⓘ, allow only your account and leave "VNC viewers may control screen with password" off. If **Remote Management** is on instead, it controls who can sign in, so your account needs access there (see [troubleshooting](docs/troubleshooting.md)).
2. Save your login password in the Keychain (it prompts, nothing is echoed):
   ```zsh
   security add-generic-password -a $(id -un) -s hermes-screen-unlock -T /usr/bin/security -w
   ```
3. Limit Screen Sharing to localhost: `sudo hermes-screen-firewall`. To undo it, run the same command with `uninstall`.
4. Check the setup with `hermes-screen doctor`. It only reads settings.
5. Try it: lock the screen (Ctrl+Cmd+Q), run `hermes-screen unlock` over SSH or from your agent, then `hermes-screen done`. If it fails, see [docs/troubleshooting.md](docs/troubleshooting.md).

### Android setup

1. Turn on Developer options and **USB debugging**, plug in, and accept the prompt.
2. Save the PIN, keyed by the serial number from `adb devices`:
   ```zsh
   security add-generic-password -a <serial> -s hermes-android-pin -T /usr/bin/security -w
   ```
3. Try it with the phone locked: `hermes-android unlock`, then `hermes-android done`.

## Usage

```zsh
hermes-screen unlock && <desktop task> ; hermes-screen done
hermes-android unlock && <phone task> ; hermes-android done
```

Both `unlock` commands do nothing if the screen is already unlocked. Neither one retries after a failed attempt, and neither types anything unless it has confirmed the lock screen or PIN pad is showing.

To drive apps on the phone once it's unlocked, [agent-device](https://github.com/callstack/agent-device) and [Argent](https://github.com/software-mansion/argent) work well (`npm i -g agent-device @swmansion/argent`).

## Limits

- After an unplanned restart with FileVault on, the Mac waits at the FileVault screen. On macOS 26+ you can unlock it over SSH and then run `hermes-screen login`, but you need a way onto your home LAN from outside (a Tailscale subnet router on another device, for example). See [docs/preboot-unlock.md](docs/preboot-unlock.md); `hermes-screen preboot` checks the setup.
- The Android swipe was tuned on a Pixel 9a running Android 16. Other phones may need a tweak.
- This trades some security for convenience. Use it on machines you control, in a place you trust.

## Credits

- [bouk/macvnc](https://github.com/bouk/macvnc) by Bouke van der Bijl. It does the Screen Sharing work; this repo installs it from upstream and doesn't copy its code.
- [Agentastic's write-up](https://www.agentastic.dev/docs/guides/remote-mac-computer-use), which showed the unlock-through-Screen-Sharing approach.
- [Sill #298](https://github.com/Saffsanity/sill/issues/298) for the no-display password bug, and [cua-driver](https://github.com/trycua/cua) for its lock-state work.
- [auto-mobile #4360](https://github.com/kaeawc/auto-mobile/issues/4360) and the [Appium UiAutomator2 unlock guide](https://appium.github.io/appium-uiautomator2-driver/latest/guides/unlock/) for the Android keyguard details.
- [DevThrottle](https://devthrottle.com/blog/run-coding-agents-on-an-unattended-mac-mini) and [Der Flounder](https://derflounder.wordpress.com/2025/10/11/unlocking-filevault-via-ssh-on-macos-tahoe/) for notes on unattended Macs and FileVault over SSH.

## License

MIT
