# Android: notes and pitfalls

Tested on a Pixel 9a running Android 16 over USB.

## Checking the state over adb

- `dumpsys trust`: `deviceLocked=1` means locked.
- `dumpsys activity activities`: `KeyguardShowing=true` means the lock screen is up.
- `dumpsys power`: `mWakefulness=Dozing|Awake|Asleep`.
- `screencap` of the lock screen comes out black, so use `uiautomator dump /data/local/tmp/x.xml` to see what's on it. `/sdcard` isn't writable while the phone is locked.

## Raising the PIN pad (Pixel, Android 16)

1. Send `KEYCODE_WAKEUP`, then `wm dismiss-keyguard`. That opens the fingerprint "alternate bouncer", not the PIN pad.
2. Swipe up from **mid-screen** (60% → 20% of the height). That opens the PIN pad (`keyguard_pin_view`).
3. **Don't swipe from the bottom edge.** The lock screen's corner shortcuts (Wallet, etc.) catch it.
4. Type only after `keyguard_pin_view` shows up in a uiautomator dump. Then `input text <PIN>` and `KEYCODE_ENTER`.
5. Run all of it in **one** `adb shell` session fed over stdin. That keeps the PIN out of the Mac's process list and fits inside the lock screen's ~7 s display timeout ([auto-mobile #4360](https://github.com/kaeawc/auto-mobile/issues/4360)).
6. Never retry automatically. Wrong attempts start Android's lockout timer.

Other phones may lay out the lock screen differently. If `unlock` reports that the PIN pad didn't appear, dump the UI and adjust the swipe in `bin/hermes-android`.

## Keeping the screen on only while working

`unlock` runs `svc power stayon usb`, and `done` runs `svc power stayon false` plus `KEYCODE_SLEEP`. That way the screen stays on during a task and nothing changes the phone's normal timeout.

## Related tools

- [agent-device](https://github.com/callstack/agent-device) (Callstack) and [Argent](https://github.com/software-mansion/argent) (Software Mansion) drive apps once the phone is unlocked. agent-device's `lock-screen unlock` deliberately refuses PIN locks, which is why this script exists.
- The Appium uiautomator2 driver has `unlockType: pin`, if you already use Appium.
