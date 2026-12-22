#!/usr/bin/env bash
# Reset the MediaTek MT7921 Bluetooth (USB 13d3:3563) without rebooting.
# Use when Bluetooth audio lags/stutters or devices won't connect (common after booting from Windows).
# Run:  sudo bash ~/dotfiles/scripts/bt-reset.sh      (zsh alias: btfix)
# Only touches Bluetooth; Wi-Fi (PCIe) and other USB devices are unaffected.

set -u
ID="13d3:3563"

if [[ $EUID -ne 0 ]]; then
  echo "Run with sudo: sudo bash $0"
  exit 1
fi

find_dev() {
  local d
  for d in /sys/bus/usb/devices/*; do
    [[ -f $d/idVendor ]] || continue
    [[ "$(cat "$d/idVendor"):$(cat "$d/idProduct")" == "$ID" ]] && { basename "$d"; return 0; }
  done
  return 1
}

dev=$(find_dev) || { echo "Bluetooth USB device $ID not found (USB controller dead? try: usbfix)"; exit 1; }
echo "==> Bluetooth chip is USB device $dev"

echo "==> Stopping bluetooth service"
systemctl stop bluetooth

echo "==> Unloading driver (btusb, btmtk)"
modprobe -r btusb btmtk 2>/dev/null || modprobe -r btusb

echo "==> Re-enumerating the chip on USB (forces fresh firmware setup)"
echo 0 >"/sys/bus/usb/devices/$dev/authorized"
sleep 2
echo 1 >"/sys/bus/usb/devices/$dev/authorized"
sleep 1

echo "==> Loading driver"
modprobe btusb
for _ in {1..20}; do
  [[ -e /sys/class/bluetooth/hci0 ]] && break
  sleep 0.5
done

echo "==> Starting bluetooth service"
systemctl start bluetooth
sleep 2

if [[ -e /sys/class/bluetooth/hci0 ]]; then
  echo "==> Bluetooth is back. Trusted devices (e.g. your headphones) should reconnect; if not, connect them from the tray."
  journalctl -k --since "-30s" --no-pager | grep -iE "hci0: (HW/SW|Device setup)" | tail -2
else
  echo "!! hci0 did not come back. Fully shut down the laptop (not restart) and power it on again."
  exit 1
fi
