#!/bin/bash
# Maakt de interne SATA-schijf leeg en zet hem klaar als losse opslag op /media/opslag.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Draai dit met sudo."; exit 1; }
TTY="${TTY:-/dev/tty}"; FSTAB="${FSTAB:-/etc/fstab}"
D="${1:-}"
if [ -z "$D" ]; then
    D="$(lsblk -dnpo NAME,TRAN | awk '$2=="sata"{print $1}')"
    [ "$(printf '%s\n' "$D" | grep -c .)" = 1 ] || { echo "Ik vind niet precies 1 SATA-schijf (gevonden: '$D'). Stop."; exit 1; }
fi
[ -b "$D" ] || { echo "$D is geen schijf."; exit 1; }
# nooit de schijf waar het systeem zelf op staat
RDEV="$(findmnt -no SOURCE /)"
if lsblk -rnpo NAME "$D" | grep -qxF "$RDEV"; then echo "Het systeem (/) staat op $D. Stop."; exit 1; fi
lsblk -o NAME,TRAN,MODEL,SIZE,MOUNTPOINTS "$D"
read -rp "ALLES op $D wordt GEWIST. Typ JA om door te gaan: " a < "$TTY"
[ "$a" = JA ] || { echo "Gestopt, niets gewist."; exit 1; }
for p in $(lsblk -rnpo NAME "$D" | tail -n +2); do umount "$p" 2>/dev/null || true; done
sgdisk --zap-all "$D" >/dev/null 2>&1 || true
sgdisk -n 1:0:0 -t 1:8300 -c 1:opslag "$D" >/dev/null
partprobe "$D" 2>/dev/null || true; udevadm settle 2>/dev/null || true
P="$(lsblk -rnpo NAME "$D" | sed -n 2p)"
[ -b "$P" ] || { echo "Partitie verscheen niet."; exit 1; }
mkfs.ext4 -F -q -L opslag -m 0 "$P"
U="$(blkid -p -o value -s UUID "$P")"
mkdir -p /media/opslag
sed -i '\# /media/opslag #d' "$FSTAB"
echo "UUID=$U /media/opslag ext4 defaults,nofail,x-systemd.device-timeout=5 0 2" >> "$FSTAB"
systemctl daemon-reload 2>/dev/null || true
mount "$P" /media/opslag
chown "${SUDO_USER:-root}:" /media/opslag
echo "Klaar: $D is nu opslag op /media/opslag ($(df -h --output=size /media/opslag | tail -1 | tr -d ' '))."
