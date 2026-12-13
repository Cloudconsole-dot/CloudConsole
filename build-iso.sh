#!/usr/bin/env bash
# Build the Cloud Console installer ISO. ISO surgery runs in a debian:trixie container (podman),
# so no host tooling is needed.
#   ./build-iso.sh          network installer (~150 MB): boots Ubuntu's kernel from the stick, then
#                           downloads the official Ubuntu 26.04 live-server image into RAM and installs
#                           from it. Needs wired internet and at least 8 GB of RAM.
#   ./build-iso.sh --full   full offline installer (~3 GB), for boxes with less RAM.
set -euo pipefail
cd "$(dirname "$0")"
MODE=net; [ "${1:-}" = --full ] && MODE=full

# Build from the current code: bring this copy up to date with GitHub first (fast-forward only;
# local commits or edits are kept and just reported).
if [ -d .git ] && command -v git >/dev/null && git fetch -q origin 2>/dev/null; then
  up=$(git rev-parse -q --verify '@{u}' 2>/dev/null || true)
  if [ -n "$up" ] && [ "$(git rev-list --count HEAD.."$up")" -gt 0 ]; then
    if git pull -q --ff-only; then echo "Updated to the latest code from GitHub ($(cat VERSION))"
    else echo "WARNING: this copy differs from GitHub and couldn't be updated automatically"; fi
  fi
fi
echo "Building Cloud Console $(cat VERSION)"

WORK=build/iso-work
OUT=build/cloud-console-installer.iso; [ $MODE = full ] && OUT=build/cloud-console-installer-full.iso
MIRROR=https://releases.ubuntu.com/26.04
mkdir -p "$WORK"

curl -fsSL "$MIRROR/SHA256SUMS" -o "$WORK/SHA256SUMS"
ISO_NAME=$(grep -o 'ubuntu-26\.04[.0-9]*-live-server-amd64\.iso' "$WORK/SHA256SUMS" | sort -V | tail -1)
[ -n "$ISO_NAME" ] || { echo "no live-server ISO listed at $MIRROR"; exit 1; }
if [ ! -f "$WORK/$ISO_NAME" ]; then
  curl -fL "$MIRROR/$ISO_NAME" -o "$WORK/$ISO_NAME.part" && mv "$WORK/$ISO_NAME.part" "$WORK/$ISO_NAME"
fi
(cd "$WORK" && grep " \*\?$ISO_NAME\$" SHA256SUMS | sha256sum -c -)

rm -rf "$WORK/payload" && mkdir -p "$WORK/payload"
cp -a payload "$WORK/payload/gfn"
cp VERSION "$WORK/payload/gfn/VERSION"
cp -a autoinstall "$WORK/payload/autoinstall"
# The network ISO boots this exact kernel, so it must download this exact image. releases.ubuntu.com
# keeps only the newest point release; older ones move to old-releases (the second menu entry).
# Plain http: the installer's early boot has no TLS. Ubuntu's image is checked by casper's md5sum.txt.
NET_URL="http://releases.ubuntu.com/26.04/$ISO_NAME"
OLD_URL="http://old-releases.ubuntu.com/releases/26.04/$ISO_NAME"

podman run --rm -v "$PWD/$WORK:/w:Z" -e ISO="$ISO_NAME" -e MODE=$MODE -e NET_URL="$NET_URL" -e OLD_URL="$OLD_URL" \
  docker.io/library/debian:trixie bash -euc '
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq && apt-get install -y -qq xorriso >/dev/null
  cd /w && rm -rf x && mkdir x
  xorriso -osirrox on -indev "$ISO" -extract /boot/grub/grub.cfg x/grub.cfg 2>/dev/null
  chmod u+w x/grub.cfg
  entry() {  # title, extra kernel arguments
    echo "menuentry \"$1\" {"; echo "  set gfxpayload=keep"
    echo "  linux /casper/vmlinuz quiet autoinstall $2 ---"; echo "  initrd /casper/initrd"; echo "}"; }
  rm -f out.iso
  if [ "$MODE" = full ]; then
    # UEFI and BIOS both boot GRUB on Ubuntu ISOs: default straight into the autoinstall after 3s.
    { echo "set default=0"; echo "set timeout=3"
      entry "Install Cloud Console" "\"ds=nocloud;s=/cdrom/autoinstall/\""
      grep -v "^set default\|^set timeout" x/grub.cfg; } > x/grub.new.cfg
    xorriso -indev "$ISO" -outdev out.iso \
      -map x/grub.new.cfg /boot/grub/grub.cfg \
      -map payload/gfn /gfn \
      -map payload/autoinstall /autoinstall \
      -boot_image any replay
  else
    # Keep only what boots (GRUB, kernel, initrd). The installer settings sit at the root of a
    # volume labelled CIDATA, where the installer (cloud-init NoCloud) looks for them by itself.
    { echo "set default=0"; echo "set timeout=3"
      echo "loadfont unicode"; echo "set menu_color_normal=white/black"; echo "set menu_color_highlight=black/light-gray"
      entry "Install Cloud Console (downloads Ubuntu, needs wired internet)" "ip=dhcp url=$NET_URL cloud-config-url=/dev/null"
      entry "Install Cloud Console (use if the first one cannot download)" "ip=dhcp url=$OLD_URL cloud-config-url=/dev/null"
    } > x/grub.new.cfg
    xorriso -indev "$ISO" -outdev out.iso -volid CIDATA \
      -rm_r /pool /dists /ubuntu /md5sum.txt -- \
      -find /casper -type f -not -name vmlinuz -not -name initrd -exec rm -- \
      -map x/grub.new.cfg /boot/grub/grub.cfg \
      -map payload/autoinstall/user-data /user-data \
      -map payload/autoinstall/meta-data /meta-data \
      -map payload/gfn /gfn \
      -map payload/autoinstall /autoinstall \
      -boot_image any replay
  fi
'
mv "$WORK/out.iso" "$OUT"
ls -lh "$OUT"
echo "Write to USB with Rufus or balenaEtcher, or: sudo dd if=$OUT of=/dev/sdX bs=4M status=progress conv=fsync"
