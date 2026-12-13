<p align="center"><img src="branding/wordmark.png" alt="Cloud Console" width="460"></p>

<p align="center"><b>Turn a small PC into a living-room game-streaming console.</b><br>
Boots straight to a full-screen, controller-driven menu. No desktop, no mouse, no fuss.</p>

<p align="center"><img src="docs/screenshots/main-menu.png" alt="Cloud Console main menu" width="900"></p>

## What it does

Cloud Console is a USB installer that turns a spare PC into a console for your TV. Switch it on and
you're on the menu; pick an app and play.

| App | What it's for |
|---|---|
| **GeForce NOW** | NVIDIA's official Linux app: play your Steam, Epic and other libraries in the cloud |
| **Moonlight** | Stream games from your own gaming PC running [Sunshine](https://github.com/LizardByte/Sunshine) |
| **Steam** | Big Picture mode, for Steam Remote Play |

Every app is the official one, installed from its own source and kept up to date automatically.

### Highlights

- **Controller first.** Everything works from a gamepad: Xbox, PlayStation, Switch Pro and 8BitDo.
  Put one in pairing mode and it connects by itself.
- **Guided first start.** A five-step wizard sets up the controller, internet, TV picture and your apps.
- **TV remote support** over HDMI-CEC (with a USB-CEC adapter). The box also switches the TV on.
- **Handy notifications:** controller connected, battery low, update available.
- **Screen sleep** after a period without input; any button wakes it.
- **Updates in one place:** the appliance, the apps and Ubuntu, from Settings or automatically every week.

## What you need

- A small PC with a 64-bit x86 CPU. AMD graphics (tested on a Ryzen 3 2200G with Vega 8) or Intel
  graphics. For the best picture, a GPU that decodes HEVC or AV1 in hardware.
- **Wired Ethernet** during installation (Wi-Fi can be set up afterwards).
- 8 GB of RAM for the small installer (less is fine with the full one).
- A USB stick (1 GB is plenty; 4 GB for the full offline installer).
- A controller (Bluetooth or USB). A Bluetooth adapter if the PC hasn't got one built in.
- Optional: a Pulse-Eight USB-CEC adapter to control the menus with your TV remote.

## Install

1. **Download** `cloud-console-installer.iso` (about 200 MB) from the
   [latest release](https://github.com/Cloudconsole-dot/CloudConsole/releases/latest).
2. **Write it to a USB stick** with [Rufus](https://rufus.ie) or [balenaEtcher](https://etcher.balena.io)
   on Windows or macOS (in Rufus, choose *DD image mode* if it asks), or `dd` on Linux.
3. **Plug the PC into wired Ethernet** and boot it from the stick.
4. The installer downloads Ubuntu (about 3 GB) and installs by itself. If the PC has one internal disk
   it's used automatically; with more, you're asked which one. **That disk is erased.**
5. The box restarts into the setup wizard.

The installer always fetches the latest Cloud Console release, so an old stick still installs the
current version.

### PCs with less than 8 GB of RAM

The small installer holds Ubuntu's image in memory while it installs, so it needs 8 GB of RAM. For
PCs with less, use the **full offline installer** (about 3 GB) instead: *link coming soon*. It's
written to a USB stick the same way.

### Build the installer yourself

On Linux with `podman` and `curl` (on Windows, use [WSL](https://learn.microsoft.com/windows/wsl/install)):

```bash
git clone https://github.com/Cloudconsole-dot/CloudConsole
cd CloudConsole
./build-iso.sh            # small network installer: build/cloud-console-installer.iso
./build-iso.sh --full     # full offline installer:  build/cloud-console-installer-full.iso
```

## Using it

| Action | Controller | Keyboard |
|---|---|---|
| Open the system menu (switch app, sound, controllers, Bluetooth, settings, power) | Hold the **Xbox button** for 3 s, or **View + Menu** for 2 s (in Steam only View + Menu: Steam uses the Xbox button for its own menu) | Ctrl+Alt+Del, or the power button |
| Close the menu, back to the game | **B** | Esc |
| Volume | Hold **View** + D-pad up/down | |

Controllers in pairing mode are paired automatically whenever no controller is connected. Settings →
Apps shows or hides each service on the main menu; hidden ones stay installed.

### Signing in

- **GeForce NOW** signs in through a browser window, the first time you open it.
- **Steam** can sign in with a QR code in the Steam mobile app.
- **Moonlight:** if your PC isn't found automatically, choose *Add PC manually* and enter its IP address.

## Updates

**System menu → Settings → Check for updates** updates the appliance (from this repository's latest
release), the apps and Ubuntu's packages, then offers a restart if one is needed. Apps also update by
themselves every Monday at 04:00. Over SSH (if turned on): `sudo gfn-update all` (or `code`, `apps`, `system`).

## Remote access

SSH is **off** by default. Turn it on in **System menu → Settings → Remote access (SSH)**. If the
password is still the default, the box sets a random 8-character one and shows it on screen. Then
log in with `ssh gfn@cloud-console.local` (or the box's IP address). Turn it off again from the same setting.

## For developers

- `./test-vm.sh` installs into a QEMU VM; `./test-vm.sh boot` starts the installed system. GeForce NOW
  needs Vulkan Video decoding, which the VM doesn't provide, so it only runs on real hardware.
- The appliance's own code lives in `payload/`; `setup-gfn-box.sh` installs it and can be re-run on a box.
- **Releasing:** bump `VERSION`, commit, then `gh release create vX.Y.Z`. Boxes pick it up on their next update.

## Licence and third-party software

Cloud Console's own code and its logo are released under the [MIT licence](LICENSE). It comes with
**no warranty**, and the installer **erases the disk you choose**.

This repository contains none of the apps it sets up. During installation each one is downloaded from
its official source and is covered by its own terms:

- **GeForce NOW**: from NVIDIA's Flatpak repository, under NVIDIA's terms of use.
- **Steam**: from Flathub, under Valve's Steam Subscriber Agreement.
- **Moonlight**: from Flathub, open source (GPL-3.0).
- **Ubuntu** and its packages: under their own licences.
- **App logo shapes on the menu cards**: downloaded at install time from [Simple Icons](https://simpleicons.org)
  (CC0), or taken from the installed apps' own icons.

Cloud Console is an independent project. It is not affiliated with or endorsed by NVIDIA, Valve,
Microsoft or the Moonlight project. GeForce NOW, NVIDIA, Steam and Xbox are
trademarks of their owners, and are named here only to describe which apps the appliance runs.
