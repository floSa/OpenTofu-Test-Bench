#!/bin/sh
# Premier démarrage de la machine : monte le disque des données, crée le mot de passe une seule fois, lance le service.
# Le mot de passe naît ici, sur le disque des données : il n'est ni dans l'état d'OpenTofu, ni dans le fichier transmis à l'hébergeur.
set -eu
DISQUE="${1:-}"
ICI="$(cd "$(dirname "$0")" && pwd)"
M="${MONTAGE:-/mnt/donnees}"
mkdir -p "$M"
if [ -n "$DISQUE" ]; then
  i=0; until [ -b "$DISQUE" ]; do i=$((i+1)); [ $i -lt 90 ] || { echo "disque absent" >&2; exit 1; }; sleep 2; done
  grep -q " $M " /etc/fstab || echo "$DISQUE $M ext4 defaults,nofail 0 2" >> /etc/fstab
  mountpoint -q "$M" || mount "$M"
  # Après un redémarrage, Docker attend le disque ; sans lui, il ne démarre pas.
  mkdir -p /etc/systemd/system/docker.service.d
  printf '[Unit]\nRequiresMountsFor=%s\n' "$M" > /etc/systemd/system/docker.service.d/disque.conf
  systemctl daemon-reload
fi
umask 077
[ -s "$M/service.env" ] || echo "MOT_DE_PASSE=$(head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n')" > "$M/service.env"
mkdir -p "$M/postgres"
cp "$M/service.env" "$ICI/.env"
printf 'DONNEES=%s\n' "$M/postgres" >> "$ICI/.env"
cd "$ICI"
docker compose up -d --build --wait
