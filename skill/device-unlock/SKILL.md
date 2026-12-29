---
name: device-unlock
description: "Use when a desktop/phone task finds a locked screen. Unlock, work, relock."
version: 1.1.0
author: Kyle Essenmacher
license: MIT
platforms: [macos]
metadata:
  hermes:
    tags: [computer-use, macos, android, adb, lock-screen]
    homepage: https://github.com/kessenma/hermes-device-unlock
---

# Device unlock (Mac + USB Android)

## When to Use

- Before a `computer_use` task on a Mac nobody is sitting at: the screen may be asleep or locked.
- Before driving a USB-attached Android phone (adb, agent-device, Argent) that has a PIN.

## Mac

```zsh
hermes-screen status     # unlocked | locked | logged-out
hermes-screen unlock     # wakes the display and unlocks via localhost Screen Sharing; idempotent
hermes-screen done       # ends the session, so macOS locks again
hermes-screen doctor     # read-only checks when unlock fails
hermes-screen login      # over SSH at the login window after a restart (asks for the password)
hermes-screen preboot    # read-only: is remote recovery after a crash set up? (docs/preboot-unlock.md)
```

- Run `unlock` before the task and `done` right after. While unlocked, the session relocks by itself after 20 min without an `unlock` call, so re-run `unlock` during long tasks.
- `logged-out` (exit 3) means the Mac restarted and nobody is logged in. Ask the user to log in. It can't be done from here.
- Exit 5 ("the Mac refused the login") means Screen Sharing turned down the sign-in before anything was typed. Run `hermes-screen doctor`, which is read-only. The usual causes are a wrong saved password, or Remote Management being on without access for the account. Don't assume a stale password without checking.
- Exit 6 means the password was typed but the screen stayed locked. Don't retry. Run `hermes-screen doctor` and follow `docs/troubleshooting.md` in the repo.
- Never click or type at the lock screen yourself, and never read the Keychain item.

## Android

```zsh
hermes-android status    # locked|unlocked (Dozing|Awake) <serial>
hermes-android unlock    # wake, PIN from Keychain, keep the screen on while plugged in
hermes-android done      # screen off + locked, back to the normal timeout
```

- Pick the device with `ANDROID_SERIAL=<serial>`. The default is the first USB device that isn't an emulator.
- Exit 7 means the PIN pad never appeared, so nothing was typed. Inspect it with `adb shell uiautomator dump`, not `screencap` (the lock screen captures black).
- Exit 6 means the PIN was entered and the phone is still locked. Don't retry, because of Android's lockout timer.
- agent-device's own `lock-screen unlock` refuses PIN locks. Run `hermes-android unlock` first.

Details and pitfalls: `docs/macos.md`, `docs/troubleshooting.md` and `docs/android.md` in the repo.

## After an unplanned restart

- `logged-out` from `status` means the Mac restarted and nobody has logged in, so `unlock` returns 3. The person has to log in: on macOS 26+ they SSH to the Mac's LAN address at the FileVault screen (unlocks the disk), then run `ssh -t <user>@<lan-ip> hermes-screen login`. Agents don't run this themselves; Hermes isn't running until it's done.
- `hermes-screen preboot` lists what's missing for that path (Remote Login, autorestart, a LAN entry point on the tailnet, key expiry). Run it when asked about remote recovery, crashes or power cuts.
