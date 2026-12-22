#!/usr/bin/env bash
# Make Linux use the SAME Bluetooth pairing key that Windows has for a device (dual-boot fix).
#
# Why: the headphones store ONE key for this computer. Windows and Linux each create their own
# key when you pair, so whichever OS paired last "wins" and the other is refused.
# This script reads the key Windows stored (offline, from the Windows SYSTEM registry file on its
# drive) and writes it into Linux's pairing record. After that, both OSes share one key.
#
# Usage (one time, and again any time you re-pair the device in either OS):
#   1. Linux: pair/connect once (so a Linux record for the device exists).
#   2. Windows: remove the device, pair it again, then SHUT DOWN (not Restart). Fast Startup must
#      be off, otherwise the new key isn't written to disk yet (the script detects that).
#   3. Linux:  sudo bash ~/dotfiles/scripts/bt-sync-windows-key.sh DEVICE_MAC [WINDOWS_PARTITION]
#      `bluetoothctl devices` shows the device address. The Windows partition is found automatically.
# Zsh alias: btsync (uses BTSYNC_DEVICE, which can be set in ~/.zshrc.local)
# The Windows drive is mounted read-only; Linux's old record is backed up next to the original.

set -euo pipefail

DEV="${1:-}"
PART="${2:-}"
DEV="${DEV^^}"

if [[ $EUID -ne 0 ]]; then
  echo "Run with sudo: sudo bash $0 DEVICE_MAC [WINDOWS_PARTITION]"
  exit 1
fi
if [[ ! $DEV =~ ^([0-9A-F]{2}:){5}[0-9A-F]{2}$ ]]; then
  echo "Give the Bluetooth address of the device, for example 00:11:22:33:44:55 (see: bluetoothctl devices)"
  exit 1
fi
for t in hivexget hivexregedit ntfs-3g python3; do
  command -v "$t" >/dev/null || { echo "Missing tool: $t (pacman -S hivex ntfs-3g python)"; exit 1; }
done

# --- Linux side: adapter + device record --------------------------------------------------
mapfile -t adapters < <(find /var/lib/bluetooth -mindepth 1 -maxdepth 1 -type d -regextype posix-extended \
  -regex '.*/([0-9A-F]{2}:){5}[0-9A-F]{2}' -printf '%f\n')
((${#adapters[@]} == 1)) || { echo "Expected exactly one Bluetooth adapter in /var/lib/bluetooth, found ${#adapters[@]}"; exit 1; }
ADAPTER="${adapters[0]}"
INFO="/var/lib/bluetooth/$ADAPTER/$DEV/info"
[[ -f $INFO ]] || { echo "No Linux pairing record for $DEV. Pair it in Linux first, then retry."; exit 1; }
echo "==> Adapter $ADAPTER, device $DEV"

# --- Windows side: mount read-only and copy the SYSTEM registry file ------------------------
work=$(mktemp -d)
mnt="$work/win"
mkdir "$mnt"
cleanup() {
  mountpoint -q "$mnt" && umount "$mnt"
  rm -rf "$work"
}
trap cleanup EXIT

find_windows() {
  local p
  while read -r p fstype; do
    [[ $fstype == ntfs ]] || continue
    findmnt -rn "$p" >/dev/null 2>&1 && continue # skip partitions that are already mounted
    if ntfs-3g -o ro "$p" "$mnt" 2>/dev/null; then
      if [[ -f $mnt/Windows/System32/config/SYSTEM ]]; then echo "$p"; return 0; fi
      umount "$mnt"
    fi
  done < <(lsblk -rno PATH,FSTYPE)
  return 1
}

if [[ -n $PART ]]; then
  ntfs-3g -o ro "$PART" "$mnt" || { echo "Could not mount $PART read-only"; exit 1; }
else
  PART=$(find_windows) || { echo "Could not find an unmounted Windows partition. Pass it as the 2nd argument."; exit 1; }
fi
HIVE_SRC="$mnt/Windows/System32/config/SYSTEM"
[[ -f $HIVE_SRC ]] || { echo "No Windows SYSTEM registry file on $PART"; exit 1; }
echo "==> Windows found on $PART (mounted read-only)"
cp "$HIVE_SRC" "$work/SYSTEM"
umount "$mnt"

# A clean shutdown leaves both sequence numbers in the hive header equal; a mismatch means Windows
# still has newer registry data only in its transaction logs (e.g. Fast Startup / hibernation).
python3 - "$work/SYSTEM" <<'EOF' || exit 1
import struct, sys
h = open(sys.argv[1], "rb").read(12)
a, b = struct.unpack("<II", h[4:12])
if a != b:
    print("!! The Windows registry is not fully written to disk (Windows was not shut down cleanly).")
    print("!! In Windows: turn off Fast Startup, then use Shut down (not Restart / not hibernate), and retry.")
    sys.exit(1)
EOF

# --- Read the key Windows holds for this adapter + device -----------------------------------
cur=$(hivexget "$work/SYSTEM" '\Select' Current 2>/dev/null || echo 1)
CS=$(printf 'ControlSet%03d' "$cur")
a_key=$(tr -d ':' <<<"${ADAPTER,,}")
d_key=$(tr -d ':' <<<"${DEV,,}")

WINKEY=$(hivexregedit --export "$work/SYSTEM" "\\$CS\\Services\\BTHPORT\\Parameters\\Keys" 2>/dev/null |
  python3 -c '
import re, sys
adapter, dev = sys.argv[1], sys.argv[2]
section = None
for line in sys.stdin:
    line = line.strip()
    m = re.match(r"\[.*\\([0-9a-fA-F]{12})\]$", line)
    if m:
        section = m.group(1).lower()
        continue
    if section == adapter:
        m = re.match(r"\"%s\"=hex:([0-9a-fA-F,]+)$" % dev, line)
        if m:
            print(m.group(1).replace(",", "").upper())
            break
' "$a_key" "$d_key")

if [[ ! $WINKEY =~ ^[0-9A-F]{32}$ ]]; then
  echo "!! Windows has no pairing key for $DEV with this adapter ($ADAPTER)."
  echo "    Adapters/devices Windows knows (addresses only, no keys):"
  hivexregedit --export "$work/SYSTEM" "\\$CS\\Services\\BTHPORT\\Parameters\\Keys" 2>/dev/null |
    python3 -c '
import re, sys
sec = None
for line in sys.stdin:
    line = line.strip()
    m = re.match(r"\[.*\\([0-9a-fA-F]{12})\]$", line)
    if m:
        sec = m.group(1); print("      adapter " + sec); continue
    m = re.match(r"\"([0-9a-fA-F]{12})\"=", line)
    if m and sec: print("        device " + m.group(1))
' || true
  echo "!! In Windows: pair the device again (it must be paired with THIS Bluetooth chip), shut down, and retry."
  exit 1
fi
echo "==> Windows key found (ends in ...${WINKEY: -4})"

# --- Write it into the Linux record (bluetoothd stopped so it can't overwrite our edit) -------
systemctl stop bluetooth
cp -p "$INFO" "$INFO.bak-$(date +%Y%m%d-%H%M%S)"
python3 - "$INFO" "$WINKEY" <<'EOF'
import sys
path, key = sys.argv[1], sys.argv[2]
lines = open(path).read().split("\n")
section, done = None, False
for i, l in enumerate(lines):
    if l.startswith("["):
        section = l
    elif section == "[LinkKey]" and l.startswith("Key="):
        old = l[4:]
        lines[i] = "Key=" + key
        done = True
        print("==> Linux key was ...%s, now ...%s" % (old[-4:], key[-4:]))
if not done:
    sys.exit("!! No [LinkKey] section in the Linux record (pairing record looks incomplete)")
open(path, "w").write("\n".join(lines))
EOF
systemctl start bluetooth
sleep 2

echo "==> Done. Switch the headphones on and connect from the Bluetooth menu (or: bluetoothctl connect $DEV)."
echo "    Both OSes now share one key. Don't re-pair in either OS; if you ever do, run this again."
