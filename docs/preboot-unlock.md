# Getting back in after an unplanned restart

A kernel panic, a power cut or a frozen Mac that you power-cycle all end the same way when FileVault is on: the Mac stops at the FileVault screen and runs nothing of yours. Hermes, Tailscale, Screen Sharing and your LaunchAgents all live on the encrypted disk.

On Apple silicon with macOS 26 or later, Apple added a small SSH server that runs at that screen. If Remote Login was on before the restart, `ssh you@<the Mac's LAN address>` with your account password unlocks the disk, and macOS finishes booting. Key login doesn't work there, because `authorized_keys` is on the locked disk.

Two things are still missing after that:

1. **A way to reach the Mac's LAN address from outside.** The Mac's own Tailscale isn't running at the FileVault screen. You need another always-on device at home that is on your tailnet and routes to the LAN: a Tailscale subnet router (an Apple TV, an Android phone or TV box that stays plugged in, a Raspberry Pi, a router that runs Tailscale), your router's own WireGuard server, or an IP-KVM.
2. **A login.** The unlock logs nobody in: macOS boots to the login window. System daemons (sshd) run, but LaunchAgents and login items, the Tailscale app and Hermes among them, wait for a login. `hermes-screen login` does that over SSH.

## Check what's in place

```zsh
hermes-screen preboot          # read-only; FAIL lines block a remote recovery
hermes-screen preboot --quiet  # only the problems (for a daily cron)
```

It checks: Apple silicon and macOS 26+, FileVault, Remote Login, `autorestart` (starting again after a power cut), the network (Ethernet, or Wi-Fi with WPA2 Personal), your Tailscale key expiry, a tailnet device that routes to this Mac's LAN address and is online, and Screen Sharing (used by `login`).

## One-time setup

1. **Remote Login on:** System Settings → General → Sharing → Remote Login.
2. **Start again after a power cut:** `sudo pmset -a autorestart 1`. Kernel panics restart the Mac regardless.
3. **A fixed LAN address:** a DHCP reservation in your router for the interface the Mac uses. Prefer Ethernet. Wi-Fi works at the FileVault screen on macOS 26.5+ if the network is open or WPA2 Personal, and was joined before.
4. **Tailscale key that doesn't expire** on the Mac and on the entry point: Tailscale admin console → Machines → … → Disable key expiry.
5. **A LAN entry point.** For an Android device that stays on a charger: Tailscale app → Settings → Subnet routing → Add route → your LAN, such as `192.168.1.0/24`. Turn on "Always-on VPN" for Tailscale in Android's VPN settings so it reconnects after a reboot. Then approve the route in the admin console (Machines → the device → Edit route settings). Other platforms: [Tailscale subnet routers](https://tailscale.com/docs/features/subnet-routers/how-to/setup).

## When it happens

From your laptop or phone, on the tailnet (any network):

```zsh
ssh you@192.168.1.50          # the LAN address. Type your account password.
# "System successfully unlocked." — the connection drops while macOS boots. Wait a minute.
ssh -t you@192.168.1.50 hermes-screen login     # asks for the password again, logs in at the login window
```

After `login`, the Tailscale app, Hermes and the rest of your login items start, and the Mac is back on its normal tailnet address.

The pre-boot server presents the same host key as the booted Mac, so a host-key warning on that first connection means something else answered at that address. Don't type the password then.

## Fire drill (do it at home, before you need it)

1. `sudo shutdown -r now` (a plain restart, not `fdesetup authrestart`, which skips the FileVault screen).
2. From a phone on mobile data with Wi-Fi off, run the two commands above.
3. Check that Hermes answers and `hermes-screen preboot` shows no FAIL lines.

## What this can't fix

A Mac that never reaches the network: Recovery mode, a boot error, or a macOS update waiting on a setup screen. Those need someone at the Mac, or an IP-KVM (JetKVM, GL.iNet Comet, NanoKVM, PiKVM).

Planned restarts don't need any of this: `sudo fdesetup authrestart` unlocks the next boot by itself.
