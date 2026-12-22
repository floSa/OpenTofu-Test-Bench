#!/usr/bin/env bash
# Chapitre 05 : le vrai fournisseur Hetzner face à une imitation locale de l'API. Aucun appel ne sort de la machine.
. "$(dirname "$0")/commun.sh"
rm -rf donnees/imite; mkdir -p donnees/imite; cp -r infra/app infra/hebergeur donnees/imite/; D=donnees/imite/hebergeur; rm -f $D/terraform.tfstate*
python3 banc-essai/opentofu/faux_hetzner.py 18208 > donnees/imite/appels.txt 2>&1 & P=$!; trap 'kill $P' EXIT; sleep 1
echo 'provider "hcloud" { endpoint = "http://127.0.0.1:18208/v1" }' > $D/imitation_override.tf
export HCLOUD_TOKEN=$(printf '0%.0s' $(seq 64)) TF_VAR_adresse_admin=203.0.113.7/32 TF_VAR_cle_ssh_publique="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIexemplefactice essai"
tofu -chdir=$D init -input=false >/dev/null
F='^  #|^Plan|^No changes|^Apply|Error:|existe|user_data|^tunnel|Destroy|forgotten'
titre "Créer"; montrer "timeout 120 tofu -chdir=$D apply -auto-approve | grep -E '$F'"
montrer "tofu -chdir=$D plan | grep -E '$F'"
titre "Changer le code de l'API : la machine est remplacée, pas le disque"
sed -i 's/Réponse simulée/Réponse imitée/' donnees/imite/app/app.py
montrer "tofu -chdir=$D plan | grep -E '$F'"
montrer "timeout 120 tofu -chdir=$D apply -auto-approve | grep -E '^Apply|Error:'"
titre "Renommer le disque dans les fichiers"
cp $D/main.tf donnees/imite/main.tf
sed -i 's/"hcloud_volume" "donnees"/"hcloud_volume" "base"/; s/hcloud_volume\.donnees\./hcloud_volume.base./' $D/main.tf
montrer "tofu -chdir=$D plan | grep -E '$F'"
montrer "timeout 120 tofu -chdir=$D apply -auto-approve 2>&1 | grep -E '^Apply|Error:|existe'"
montrer "curl -s http://127.0.0.1:18208/v1/volumes | python3 -c \"import sys,json;print([(v['id'],v['name'],v['protection']) for v in json.load(sys.stdin)['volumes']])\""
titre "La protection « delete_protection » seule, sans destroy = false"
rm -f $D/terraform.tfstate*; kill $P; wait $P 2>/dev/null
python3 banc-essai/opentofu/faux_hetzner.py 18208 > donnees/imite/appels.txt 2>&1 & P=$!; sleep 1
sed '/destroy = false/d' donnees/imite/main.tf > $D/main.tf
timeout 120 tofu -chdir=$D apply -auto-approve | grep -E '^Apply|Error:'
montrer "timeout 120 tofu -chdir=$D destroy -auto-approve 2>&1 | grep -E 'Destroy|Error:'"
montrer "grep -E 'volumes/[0-9]+(/actions/change_protection)? ' donnees/imite/appels.txt | tail -3"
titre "Avec destroy = false : tout détruire, sauf le disque"
rm -f $D/terraform.tfstate*; cp donnees/imite/main.tf $D/main.tf
kill $P; wait $P 2>/dev/null
python3 banc-essai/opentofu/faux_hetzner.py 18208 > donnees/imite/appels.txt 2>&1 & P=$!; sleep 1
timeout 120 tofu -chdir=$D apply -auto-approve | grep -E '^Apply|Error:'
montrer "timeout 120 tofu -chdir=$D destroy -auto-approve 2>&1 | grep -E 'Destroy|Error:|^Plan'"
montrer "curl -s http://127.0.0.1:18208/v1/volumes | python3 -c \"import sys,json;print([v['name'] for v in json.load(sys.stdin)['volumes']])\""
