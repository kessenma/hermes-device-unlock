# Troubleshooting the Mac unlock

Start here:

```zsh
hermes-screen doctor
```

It only reads settings and logs. It never types anything or unlocks the screen. Each `FAIL` line points to a section below.

## "macvnc: the Mac refused the login"

Screen Sharing turned down the sign-in before anything was typed at the lock screen. There are two possible causes. Check them in this order.

### 1. Is the saved password right?

This checks the Keychain item against your account without touching the lock screen:

```zsh
pw=$(security find-generic-password -a $(id -un) -s hermes-screen-unlock -w)
dscl . -authonly $(id -un) "$pw" >/dev/null 2>&1 && echo OK || echo FAILED
unset pw
```

Run it only once. A wrong `-authonly` counts as a failed login. If it prints `FAILED`, save the password again (see below).

### 2. Remote Management is on, and your account has no access there

If the password is `OK` and the login is still refused, check Remote Management. When **System Settings → General → Sharing → Remote Management** (Apple Remote Desktop) is on, it decides who can sign in to Screen Sharing. The Screen Sharing "Allow access for" list no longer applies. An account with no Remote Management access is refused even with the right password. The log shows `Authentication: FAILED :: User Name: <you> :: Type: DH`.

`hermes-screen doctor` reports this as "Remote Management is on but <you> has no access there."

To fix it, either turn Remote Management off and Screen Sharing on in Sharing settings, or give your account access. Over SSH:

```zsh
K=/System/Library/CoreServices/RemoteManagement/ARDAgent.app/Contents/Resources/kickstart
sudo $K -configure -allowAccessFor -specifiedUsers
sudo $K -configure -users $(id -un) -access -on -privs -all
sudo $K -restart -agent
```

Remote Management can get turned on while you're setting up other remote access. It can stay on for weeks before an unlock fails.

### Other checks

- Screen Sharing is listening: `nc -z -G 2 127.0.0.1 5900`
- With Remote Management off, your account is in the Screen Sharing list: `dseditgroup -o checkmember -m $(id -un) com.apple.access_screensharing`
- The server's own log (macOS keeps only about a day of this detail):
  ```zsh
  /usr/bin/log show --last 1h --style compact \
    --predicate 'process == "screensharingd" AND eventMessage CONTAINS "Authentication:"'
  ```

## "still locked after typing the password"

The sign-in worked, but the lock screen didn't accept what was typed.

- **A dropped first keystroke.** The first key at the lock screen only focuses the password field, so one character went missing and a correct password failed. `hermes-screen` now sends a throwaway Backspace, clears the field, and then types. If you changed that sequence, check it with a capture before pressing Return. Type the password, don't press Return, then capture and count the dots:
  ```zsh
  pw=$(security find-generic-password -a $(id -un) -s hermes-screen-unlock -w)
  MACVNC_PASSWORD=$pw macvnc localhost -u $(id -un) move:10,10 move:20,20 pause:1 \
    key:backspace pause:0.5 key:cmd+a key:backspace password pause:0.7 capture:/tmp/lock.png \
    key:cmd+a key:backspace
  unset pw
  ```
  The dots should match the password's length. The last two keys clear the field again.
- **The saved password is wrong.** Run the check in section 1.
- **No display.** On macOS 27.x the lock screen can reject a correct password when no display is active. The script wakes the display first. A headless Mac mini may need an HDMI dummy plug.

The script never retries on its own, because repeated wrong passwords throttle the account.

## Saving the Keychain item over SSH

Over SSH the login keychain is locked and macOS can't show a prompt, so `security` fails with `User interaction is not allowed`. Updating an existing item with `-U` fails there too (`SecKeychainItemSetAccess`). Unlock the keychain, delete the old item, then add a new one:

```zsh
security unlock-keychain ~/Library/Keychains/login.keychain-db
security delete-generic-password -a $(id -un) -s hermes-screen-unlock
security add-generic-password -a $(id -un) -s hermes-screen-unlock -T /usr/bin/security -w
```

If `unlock-keychain` accepts your password, you know you're typing the right one. `add-generic-password` never checks the password; it stores whatever you type.

## "logged-out"

The Mac restarted and nobody has logged in yet. With FileVault on, someone has to log in once. See "FileVault after a reboot" in [macos.md](macos.md).
