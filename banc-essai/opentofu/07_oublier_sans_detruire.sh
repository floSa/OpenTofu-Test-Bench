#!/usr/bin/env bash
# Chapitre 06 : destroy = false (OpenTofu 1.12 et suivants) face à un renommage.
. "$(dirname "$0")/commun.sh"
D=donnees/oublier; rm -rf $D; mkdir -p $D
ecrire() { printf 'terraform {\n  required_providers {\n    docker = {\n      source  = "kreuzwerker/docker"\n      version = "4.7.0"\n    }\n  }\n}\n\nresource "docker_volume" "%s" {\n  name = "banc-tofu-oublier"\n  lifecycle {\n    destroy = false\n  }\n}\n' "$1" > $D/main.tf; }
ecrire donnees; tofu -chdir=$D init -input=false >/dev/null
montrer "tofu -chdir=$D apply -auto-approve | grep ^Apply"
docker run --rm --name banc-tofu-ecrit --memory 64m -v banc-tofu-oublier:/v busybox sh -c 'echo precieux > /v/fichier'
titre "Renommer la ressource"; ecrire donnees_base
montrer "tofu -chdir=$D plan | grep -E '^  #|^Plan|forgotten|│'"
montrer "tofu -chdir=$D apply -auto-approve | grep -E '^Apply|Error|forgotten'"
montrer "docker run --rm --name banc-tofu-lit --memory 64m -v banc-tofu-oublier:/v busybox cat /v/fichier"
titre "tofu destroy ne l'efface pas non plus"
montrer "tofu -chdir=$D destroy -auto-approve | grep -E '^  #|^Plan|Destroy|forgotten'"
montrer "docker volume ls -q --filter name=banc-tofu-oublier"
docker volume rm banc-tofu-oublier >/dev/null && echo "[volume d'essai supprimé à la main]"
