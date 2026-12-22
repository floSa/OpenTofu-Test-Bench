#!/usr/bin/env bash
# Chapitre 08 : deux personnes, deux dossiers. D'abord sans état partagé, puis avec un état dans PostgreSQL.
. "$(dirname "$0")/commun.sh"; libre
B=donnees/a-deux; rm -rf $B; mkdir -p $B; cp -r banc-essai/opentofu/petit $B/alice; cp -r banc-essai/opentofu/petit $B/bob
trap 'docker rm -f banc-tofu-etat >/dev/null 2>&1' EXIT
exec > >(sed -u -E "s/Who: .*/Who:       personne@machine/")
F='^  #|^No changes|^Plan|^Apply|Error|already'
titre "1. Chacun son fichier d'état"
for q in alice bob; do tofu -chdir=$B/$q init -input=false >/dev/null; done
montrer "tofu -chdir=$B/alice apply -auto-approve | grep -E '^Apply'"
montrer "tofu -chdir=$B/bob plan | grep -E '$F'"
montrer "tofu -chdir=$B/bob apply -auto-approve | grep -E '^Apply|Error'"
montrer "docker volume ls --filter name=banc-tofu-petit"
echo "[Bob détruit ce qu'il croit être à lui]"
montrer "tofu -chdir=$B/bob destroy -auto-approve | grep -E 'Destroy complete'"
montrer "tofu -chdir=$B/alice plan | grep -E '$F'"
tofu -chdir=$B/alice destroy -auto-approve | grep 'Destroy complete'
titre "2. Un état partagé dans PostgreSQL"
export PGPASSWORD=$(python3 -c "import secrets;print(secrets.token_hex(16))")
docker run -d --name banc-tofu-etat --memory 512m -e POSTGRES_PASSWORD=$PGPASSWORD -p 127.0.0.1:18210:5432 postgres:17.12-alpine >/dev/null
for _ in $(seq 40); do docker exec banc-tofu-etat pg_isready -h 127.0.0.1 -U postgres >/dev/null && break; sleep 0.5; done
export PG_CONN_STR="postgres://postgres@127.0.0.1:18210/postgres?sslmode=disable"
for q in alice bob; do rm -rf $B/$q/.terraform $B/$q/terraform.tfstate*
printf 'terraform {\n  backend "pg" {}\n}\n' > $B/$q/backend.tf
montrer "tofu -chdir=$B/$q init -input=false | grep -iE 'backend|initialized'"; done
montrer "tofu -chdir=$B/alice apply -auto-approve | grep -E '^Apply'"
montrer "tofu -chdir=$B/bob plan | grep -E '$F'"
montrer "ls $B/bob"
titre "3. Les deux appliquent en même temps"
tofu -chdir=$B/alice apply -auto-approve -var version_donnees=2 > $B/alice.txt 2>&1 & P=$!; sleep 3
montrer "tofu -chdir=$B/bob apply -auto-approve -var version_donnees=3"
wait $P; echo "Alice : $(grep ^Apply $B/alice.txt)"
echo "[avec de la patience : Bob attend son tour]"
tofu -chdir=$B/alice apply -auto-approve -var version_donnees=4 > $B/alice.txt 2>&1 & P=$!; sleep 3
montrer "tofu -chdir=$B/bob apply -auto-approve -lock-timeout=60s -var version_donnees=5 | grep -E '^Apply|lock'"
wait $P; echo "Alice : $(grep ^Apply $B/alice.txt)"
titre "4. L'état dans la base est-il chiffré ?"
montrer "docker exec banc-tofu-etat psql -U postgres -Atc \"select name, length(data), data like '%random_password%' as lisible from terraform_remote_state.states\""
titre "5. Déplacer un état local vers l'état partagé"
tofu -chdir=$B/bob destroy -auto-approve | grep 'Destroy complete'
rm -rf $B/alice/.terraform $B/alice/backend.tf; tofu -chdir=$B/alice init -input=false >/dev/null
montrer "tofu -chdir=$B/alice apply -auto-approve | grep -E '^Apply'"
printf 'terraform {\n  backend "pg" {}\n}\n' > $B/alice/backend.tf
montrer "tofu -chdir=$B/alice init -migrate-state -force-copy | grep -iE 'backend|copy|initialized'"
montrer "tofu -chdir=$B/bob plan | grep -E '$F'"
montrer "ls -l $B/alice | awk 'NR>1{print \$5, \$9}'; grep -c random_password $B/alice/terraform.tfstate.backup"
titre "Nettoyage"; tofu -chdir=$B/bob destroy -auto-approve | grep 'Destroy complete'
