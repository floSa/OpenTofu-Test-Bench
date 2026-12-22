#!/usr/bin/env bash
# Chapitre 06 : les erreurs qui coûtent cher, provoquées dans une copie de travail (donnees/erreurs).
. "$(dirname "$0")/commun.sh"; libre
rm -rf donnees/erreurs; mkdir -p donnees/erreurs; cp -r infra/app infra/local donnees/erreurs/
rm -rf donnees/erreurs/local/.terraform; D=donnees/erreurs/local; A=http://127.0.0.1:18200
F='^  #|^Plan|^No changes|Error|already|│ [A-Z]|^Apply|will be|imported'
tofu -chdir=$D init -input=false >/dev/null
appliquer() { tofu -chdir=$D plan -input=false -out=e.tfplan "$@" >/dev/null && garde $D e.tfplan && tofu -chdir=$D apply -input=false e.tfplan 2>&1 | grep -E "$F|Creating|Destroying|Modifying"; }
question() { curl -s -o /dev/null -X POST "$A/question?texte=$1"; }
attendre() { for _ in $(seq 40); do curl -sf -m 2 $A/sante >/dev/null && return; sleep 0.5; done; }
appliquer >/dev/null; question une; question deux

exec > >(sed -u -E 's/Who: .*/Who:       personne@machine/; s/(imported from ")[A-Za-z0-9]{24}"/\1(masqué)"/; s/(result += ")[^"]+/\1(masqué)/')
titre "A1. Conteneur supprimé hors d'OpenTofu"
montrer "docker rm -f banc-tofu-api"
montrer "tofu -chdir=$D plan | grep -E '$F'"
appliquer; montrer "curl -s $A/sante"
titre "A2. Mémoire changée hors d'OpenTofu"
montrer "docker update --memory 256m --memory-swap 256m banc-tofu-api"
montrer "tofu -chdir=$D plan -detailed-exitcode | grep -E '$F|memory'; echo code \${PIPESTATUS[0]}"
montrer "tofu -chdir=$D plan -refresh-only | grep -E '$F|memory|Note'"
appliquer
titre "A3. Ce que le plan ne voit pas : une table et un conteneur ajoutés à la main"
montrer "docker exec banc-tofu-base psql -U postgres -c 'CREATE TABLE ajoutee_a_la_main (x int)'"
docker run -d --name banc-tofu-intrus --network banc-tofu-reseau --memory 64m busybox sleep 600 >/dev/null
montrer "tofu -chdir=$D plan | grep -E '$F'"
docker rm -f banc-tofu-intrus >/dev/null

titre "B1. Fichier d'état perdu"
cp $D/terraform.tfstate donnees/erreurs/etat-de-secours.json
rm -f $D/terraform.tfstate $D/terraform.tfstate.backup
montrer "tofu -chdir=$D plan | grep -E '$F'"
appliquer
montrer "tofu -chdir=$D state list"
montrer "docker network ls --filter name=banc-tofu- --format '{{.ID}} {{.Name}}'"
montrer "tofu -chdir=$D plan -destroy | grep -E '$F'"
echo "[nettoyage du réseau en double, s'il existe]"
N=$(tofu -chdir=$D show -json | python3 -c "import sys,json;print(next((r['values']['id'] for r in json.load(sys.stdin).get('values',{}).get('root_module',{}).get('resources',[]) if r['type']=='docker_network'),''))")
V=$(python3 -c "import json;print(next(i['attributes']['id'] for r in json.load(open('donnees/erreurs/etat-de-secours.json'))['resources'] if r['type']=='docker_network' for i in r['instances']))")
[ -n "$N" ] && [ "$N" != "$V" ] && montrer "docker network rm $N"
titre "B2. Sans copie de l'état : reprendre l'existant par des blocs import"
rm -f $D/terraform.tfstate*
MDP=$(python3 -c "import json;print(next(i['attributes']['result'] for r in json.load(open('donnees/erreurs/etat-de-secours.json'))['resources'] if r['type']=='random_password' for i in r['instances']))")
cat > $D/reprise.tf <<EOT
import {
  to = docker_network.prive
  id = "$V"
}
import {
  to = docker_volume.donnees
  id = "banc-tofu-donnees"
}
import {
  to = docker_container.base
  id = "$(docker inspect -f '{{.Id}}' banc-tofu-base)"
}
import {
  to = docker_container.api
  id = "$(docker inspect -f '{{.Id}}' banc-tofu-api)"
}
import {
  to = random_password.base
  id = "$MDP"
}
EOT
montrer "tofu -chdir=$D plan | grep -E '$F|forces'"
rm -f $D/reprise.tf
titre "B3. Avec une copie de l'état"
montrer "cp donnees/erreurs/etat-de-secours.json $D/terraform.tfstate"
montrer "tofu -chdir=$D plan | grep -E '$F'"
montrer "curl -s $A/sante"

titre "C. État modifié à la main"
cp $D/terraform.tfstate donnees/erreurs/etat-sain.json
I=$(docker inspect -f '{{.Id}}' banc-tofu-api)
sed -i "s/$I/${I/${I:0:4}/0000}/g" $D/terraform.tfstate
echo "[quatre caractères de l'identifiant de l'API remplacés dans terraform.tfstate]"
montrer "tofu -chdir=$D plan | grep -E '$F'"
appliquer
cp donnees/erreurs/etat-sain.json $D/terraform.tfstate
sed -i '0,/,/s/,//' $D/terraform.tfstate
echo "[une virgule retirée]"
montrer "tofu -chdir=$D plan"
cp donnees/erreurs/etat-sain.json $D/terraform.tfstate
montrer "tofu -chdir=$D plan | grep -E '$F'"

titre "D1. Renommer une ressource : le volume de la base"
montrer "curl -s $A/sante"
sed -i 's/"docker_volume" "donnees"/"docker_volume" "donnees_base"/; s/docker_volume\.donnees\./docker_volume.donnees_base./' $D/main.tf
montrer "tofu -chdir=$D plan | grep -E '$F'"
tofu -chdir=$D plan -input=false -out=e.tfplan >/dev/null
montrer "tofu -chdir=$D show -json e.tfplan | python3 service/relire_plan.py"
titre "D2. Le même renommage avec un bloc moved"
printf 'moved {\n  from = docker_volume.donnees\n  to   = docker_volume.donnees_base\n}\n' > $D/moved.tf
montrer "tofu -chdir=$D plan | grep -E '$F|moved'"
titre "D3. prevent_destroy protège-t-il d'un renommage ?"
rm $D/moved.tf; cp $D/main.tf donnees/erreurs/main-renomme.tf
python3 - $D/main.tf <<'P'
import sys
p=sys.argv[1]; t=open(p).read(); a='name = "banc-tofu-donnees"\n'
open(p,'w').write(t.replace(a, a+'  lifecycle {\n    prevent_destroy = true\n  }\n'))
P
montrer "grep -A5 docker_volume.*donnees_base $D/main.tf | head -6"
montrer "tofu -chdir=$D plan | grep -E '$F'"
echo "[même protection, sans renommer : demander la destruction]"
sed 's/donnees_base/donnees/g' $D/main.tf > $D/x && mv $D/x $D/main.tf
montrer "tofu -chdir=$D plan -destroy 2>&1 >/dev/null"
cp donnees/erreurs/main-renomme.tf $D/main.tf
titre "D4. Appliquer le renommage du volume seul : Docker refuse d'effacer un volume en service"
appliquer
montrer "curl -s -m 10 $A/sante"
titre "D5. Renommer le volume et la base ensemble (rangement dans un module, par exemple)"
cp -r infra/local/main.tf $D/main.tf; cp donnees/erreurs/etat-sain.json $D/terraform.tfstate
montrer "curl -s $A/sante"
sed -i 's/"docker_volume" "donnees"/"docker_volume" "donnees_base"/; s/docker_volume\.donnees\./docker_volume.donnees_base./; s/"docker_container" "base"/"docker_container" "postgres"/; s/docker_container\.base/docker_container.postgres/' $D/main.tf
montrer "tofu -chdir=$D plan | grep -E '$F'"
echo "[les deux mêmes renommages, chacun avec son bloc moved]"
printf 'moved {\n  from = docker_volume.donnees\n  to   = docker_volume.donnees_base\n}\nmoved {\n  from = docker_container.base\n  to   = docker_container.postgres\n}\n' > $D/moved.tf
montrer "tofu -chdir=$D plan | grep -E '$F|moved'"
rm $D/moved.tf; echo "[sans ces blocs, appliquer, puis relancer après l'erreur]"
appliquer; appliquer; attendre
montrer "curl -s -m 10 $A/sante"
montrer "tofu -chdir=$D plan | grep -E '$F'"

titre "E1. Deux personnes, le même dossier, en même temps"
tofu -chdir=$D plan -replace=docker_container.api -out=lent.tfplan >/dev/null; garde $D lent.tfplan
tofu -chdir=$D apply lent.tfplan > donnees/erreurs/premier.txt 2>&1 & P=$!; sleep 1.2
montrer "tofu -chdir=$D plan -replace=docker_container.api"
wait $P; grep ^Apply donnees/erreurs/premier.txt
titre "E2. Appliquer un plan devenu vieux"
tofu -chdir=$D plan -var modele=vieux -out=vieux.tfplan >/dev/null
appliquer -var modele=recent
montrer "tofu -chdir=$D apply vieux.tfplan"

titre "F. Secret en clair dans l'état"
montrer "tofu -chdir=$D state show random_password.base | grep result"
MDP=$(python3 -c "import json;print(next(i['attributes']['result'] for r in json.load(open('$D/terraform.tfstate'))['resources'] if r['type']=='random_password' for i in r['instances']))")
echo "[nombre de lignes de terraform.tfstate contenant le mot de passe en clair : $(grep -c "$MDP" $D/terraform.tfstate)]"
echo "[droits du fichier : $(stat -c %A $D/terraform.tfstate)]"
tofu -chdir=$D plan -var modele=autre -out=secret.tfplan >/dev/null
echo "[dans un plan enregistré : $(tofu -chdir=$D show -json secret.tfplan | grep -c "$MDP") ligne(s) JSON le contiennent]"
titre "Nettoyage"; tofu -chdir=$D destroy -auto-approve | grep -E "Destroy complete|Error"
