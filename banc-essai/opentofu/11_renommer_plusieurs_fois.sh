#!/usr/bin/env bash
# Chapitre 06 : le renommage du volume et de la base, répété. Le résultat dépend de l'ordre, non garanti, des opérations.
. "$(dirname "$0")/commun.sh"; libre
D=donnees/renommer/local; A=http://127.0.0.1:18200
neuf() { rm -rf donnees/renommer; mkdir -p donnees/renommer; cp -r infra/app infra/local donnees/renommer/; rm -rf $D/.terraform $D/terraform.tfstate*
  tofu -chdir=$D init -input=false >/dev/null; tofu -chdir=$D apply -auto-approve >/dev/null 2>&1
  for i in 1 2; do curl -s -o /dev/null -X POST "$A/question?texte=$i"; done; }
compter() { for _ in $(seq 20); do N=$(curl -s -m 5 $A/sante | grep -oE '"questions":[0-9]+' | cut -d: -f2); [ -n "$N" ] && break; sleep 1; done; echo "${N:-sans réponse}"; }
bilan() { avant=$(compter); for k in 1 2; do tofu -chdir=$D apply -auto-approve > $D/$k.txt 2>&1; echo "    application $k : $(grep -m1 -oE '^Apply.*|already in use by container|timeout while waiting.*in_use|Error: .{0,60}' $D/$k.txt | head -1)"; done
  echo "  questions : $avant avant, $(compter) après ; plan suivant : $(tofu -chdir=$D plan | grep -E '^No changes|^Plan')"; }
fin() { tofu -chdir=$D destroy -auto-approve >/dev/null 2>&1; docker rm -f banc-tofu-base banc-tofu-api >/dev/null 2>&1; docker volume rm banc-tofu-donnees banc-tofu-donnees-base >/dev/null 2>&1; docker network rm banc-tofu-reseau >/dev/null 2>&1; docker image rm banc-tofu-api:local >/dev/null 2>&1; }
trap fin EXIT
titre "Changer les noms dans les fichiers seulement"
for t in $(seq "${1:-6}"); do neuf; echo "tour $t"
sed -i 's/"docker_volume" "donnees"/"docker_volume" "donnees_base"/; s/docker_volume\.donnees\./docker_volume.donnees_base./; s/"docker_container" "base"/"docker_container" "postgres"/; s/docker_container\.base/docker_container.postgres/' $D/main.tf
bilan; fin; done
titre "Changer le nom du volume dans Docker (réglage name)"
for t in 1 2; do neuf; echo "tour $t"; sed -i 's/"banc-tofu-donnees"/"banc-tofu-donnees-base"/' $D/main.tf
tofu -chdir=$D plan | grep -E '^  #|^Plan|name .*forces|volume_name'; bilan; fin; done
