#!/bin/bash
# Installer early-command: if the box has exactly one internal disk, install to it without asking
# (drops the interactive storage screen from the autoinstall config, which subiquity re-reads
# after early-commands). USB disks, removable media, the install stick itself and anything under
# 16 GB never count. With two or more internal disks the storage screen stays, so the right one
# is picked by hand.
CFG=/autoinstall.yaml
LOG=/tmp/pick-disk.log
exec >>"$LOG" 2>&1
[ -f "$CFG" ] || { echo "no $CFG"; exit 0; }
media=$(lsblk -sprno NAME,TYPE "$(findmnt -no SOURCE /cdrom 2>/dev/null)" 2>/dev/null | awk '$2=="disk"{print $1; exit}')
# Network ISO: /cdrom is Ubuntu's image in RAM; the stick we booted from carries the CIDATA label.
stick=$(lsblk -sprno NAME,TYPE "$(findmnt -no SOURCE /run/cc 2>/dev/null)" 2>/dev/null | awk '$2=="disk"{print $1; exit}')
cands=()
while read -r name type tran rm size; do
  [ "$type" = disk ] || continue
  case "$name" in /dev/loop*|/dev/sr*|/dev/zram*|/dev/ram*) continue ;; esac
  [ "$tran" = usb ] && continue
  [ "$rm" = 1 ] && continue
  [ "$name" = "$media" ] && continue
  [ "$name" = "$stick" ] && continue
  [ "${size:-0}" -ge 16000000000 ] || continue
  cands+=("$name")
done < <(lsblk -dbpno NAME,TYPE,TRAN,RM,SIZE | awk '{ if (NF==4) print $1,$2,"-",$3,$4; else print }')
echo "install media: ${media:-?}  candidates: ${cands[*]:-none}"
if [ "${#cands[@]}" -eq 1 ]; then
  # Edit as YAML (subiquity writes lists on their own lines, so line edits would break it).
  # On any problem the file is left alone and the storage screen simply stays.
  python3 - "$CFG" "${cands[0]}" <<'PY' && echo "installing to ${cands[0]} automatically"
import sys, yaml
path, disk = sys.argv[1], sys.argv[2]
with open(path) as f:
    doc = yaml.safe_load(f)
cfg = doc["autoinstall"] if isinstance(doc, dict) and "autoinstall" in doc else doc
secs = [s for s in cfg.get("interactive-sections", []) if s != "storage"]
if secs:
    cfg["interactive-sections"] = secs
else:
    cfg.pop("interactive-sections", None)
cfg["storage"] = {"layout": {"name": "direct", "match": {"path": disk}}}
tmp = path + ".new"
with open(tmp, "w") as f:
    yaml.safe_dump(doc, f, default_flow_style=False, sort_keys=False)
import os
os.replace(tmp, path)
PY
fi
