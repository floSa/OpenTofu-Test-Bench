#!/usr/bin/env bash
# Chapitre 05 : tout ce qui se vérifie sans compte chez l'hébergeur.
. "$(dirname "$0")/commun.sh"; libre
D=infra/hebergeur; V=$PWD/donnees/vm
exec > >(sed -u "s|$PWD|<depot>|g")
titre "1. Fichiers valides, tests avec fournisseur simulé"
tofu -chdir=$D init -input=false >/dev/null
montrer "tofu -chdir=$D validate"; montrer "tofu -chdir=$D test"
titre "2. Plan avec le vrai fournisseur, une clé factice et une adresse fermée : aucun appel ne sort"
rm -rf donnees/copie; mkdir -p donnees/copie; cp -r infra/app infra/hebergeur donnees/copie/; H=donnees/copie/hebergeur
echo 'provider "hcloud" { endpoint = "http://127.0.0.1:9/v1" }' > $H/adresse_fermee_override.tf
export HCLOUD_TOKEN=$(printf '0%.0s' $(seq 64))
tofu -chdir=$H init -input=false >/dev/null
export TF_VAR_adresse_admin=203.0.113.7/32 TF_VAR_cle_ssh_publique="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIexemplefactice essai"
montrer "tofu -chdir=$H plan -out=h.tfplan | grep -E '^  #|^Plan|server_type|location |size |delete_protection|Error'"
montrer "tofu -chdir=$H plan -destroy 2>&1 | tail -5"
montrer "TF_VAR_adresse_admin=0.0.0.0/0 tofu -chdir=$H plan 2>&1 | grep -A4 Error"
montrer "timeout 60 tofu -chdir=$H apply h.tfplan 2>&1 | grep -E '^Apply|Error|refused' | head -3"
titre "3. Le fichier de premier démarrage est accepté par cloud-init (Ubuntu 24.04)"
rm -rf donnees/rendu; mkdir -p donnees/rendu
echo 'templatefile("cloud-init.yaml.tftpl", {app_py=filebase64("../app/app.py"), dockerfile=filebase64("../app/Dockerfile"), compose=filebase64("compose.yaml"), demarrer=filebase64("demarrer.sh"), disque="/dev/disk/by-id/scsi-0HC_Volume_2001"})' \
 | tofu -chdir=$D console | sed '/^<<EOT$/d;/^EOT$/d' > donnees/rendu/cloud-init.yaml
echo "taille : $(wc -c < donnees/rendu/cloud-init.yaml) octets (maximum 32768)"
montrer "docker run --rm --name banc-tofu-cloudinit --memory 1g -v $PWD/donnees/rendu:/r:ro ubuntu:24.04 sh -c 'apt-get update -qq >/dev/null; DEBIAN_FRONTEND=noninteractive apt-get install -y -qq cloud-init >/dev/null 2>&1; cloud-init schema -c /r/cloud-init.yaml; apt-cache policy docker.io docker-compose-v2 | grep -E \"^docker|Candidate\"'"
titre "4. Les fichiers déposés par cloud-init lancent vraiment le service (ici, sur cette machine)"
python3 - <<'P'
import base64,os,re
for l in open("donnees/rendu/cloud-init.yaml"):
    m=re.search(r'path: /opt/service-ia/([^,]+),.*content: "([^"]*)"',l)
    if m:
        p="donnees/rendu/opt/"+m[1]; os.makedirs(os.path.dirname(p),exist_ok=True)
        open(p,"wb").write(base64.b64decode(m[2])); os.chmod(p,0o755 if p.endswith(".sh") else 0o644); print("extrait",p)
P
mkdir -p "$V"; export COMPOSE_PROJECT_NAME=banc-tofu-vm MONTAGE="$V" PORT=18205
C="docker compose --project-directory donnees/rendu/opt"
sh donnees/rendu/opt/demarrer.sh 2>&1 | tail -4
montrer "curl -s -X POST 'http://127.0.0.1:18205/question?texte=bonjour'"
montrer "curl -s http://127.0.0.1:18205/sante"
echo "[machine remplacée : tout est effacé sauf le disque des données, puis premier démarrage rejoué]"
$C down 2>&1 | tail -1; rm -f donnees/rendu/opt/.env
sh donnees/rendu/opt/demarrer.sh 2>&1 | tail -2
montrer "curl -s http://127.0.0.1:18205/sante"
titre "Nettoyage"; $C down --rmi local 2>&1 | tail -3
docker run --rm --name banc-tofu-menage -v "$PWD/donnees:/d" busybox rm -rf /d/vm
