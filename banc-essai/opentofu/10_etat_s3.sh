#!/usr/bin/env bash
# Chapitre 08 : l'état dans un stockage compatible S3 (MinIO, en local), avec verrou et anciennes versions.
. "$(dirname "$0")/commun.sh"; libre
B=donnees/s3; rm -rf $B; mkdir -p $B; for q in alice bob; do cp -r banc-essai/opentofu/petit $B/$q; done
trap 'docker rm -f banc-tofu-s3 >/dev/null 2>&1' EXIT
exec > >(sed -u -E "s/[a-z]+@$(hostname)/personne@machine/; s/ +$//")
export AWS_ACCESS_KEY_ID=essai AWS_SECRET_ACCESS_KEY=$(python3 -c "import secrets;print(secrets.token_hex(16))")
docker run -d --name banc-tofu-s3 --memory 512m -p 127.0.0.1:18211:9000 -e MINIO_ROOT_USER=$AWS_ACCESS_KEY_ID -e MINIO_ROOT_PASSWORD=$AWS_SECRET_ACCESS_KEY \
  minio/minio@sha256:14cea493d9a34af32f524e538b8346cf79f3321eff8e708c1e2960462bd8936e server /data >/dev/null
for _ in $(seq 40); do curl -sf http://127.0.0.1:18211/minio/health/live && break; sleep 0.5; done
mc() { docker exec banc-tofu-s3 mc "$@"; }
mc alias set l http://127.0.0.1:9000 $AWS_ACCESS_KEY_ID $AWS_SECRET_ACCESS_KEY >/dev/null; mc mb --with-versioning l/etats
F='^No changes|^Plan|^Apply|Error'
for q in alice bob; do cat > $B/$q/backend.tf <<'T'
terraform {
  backend "s3" {
    bucket                      = "etats"
    key                         = "service-ia.tfstate"
    region                      = "eu-west-1"
    endpoints                   = { s3 = "http://127.0.0.1:18211" }
    use_lockfile                = true
    use_path_style              = true
    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
  }
}
T
montrer "tofu -chdir=$B/$q init -input=false | grep -E 'Successfully|Error'"; done
montrer "tofu -chdir=$B/alice apply -auto-approve | grep -E '$F'"
montrer "tofu -chdir=$B/bob plan | grep -E '$F'"
titre "Deux applications à la même seconde, cinq fois"
for i in 1 2 3 4 5; do
  for q in alice bob; do tofu -chdir=$B/$q apply -auto-approve -var version_donnees=$q$i > $B/$q.txt 2>&1 & declare P$q=$!; done; wait $Palice $Pbob
  for q in alice bob; do echo "tour $i, $q : $(grep -m1 -E '^Apply|^Error: Error' $B/$q.txt)"; done
done
echo; grep -A12 "Error message" $B/alice.txt $B/bob.txt | cut -d: -f2- | cut -c1-160 | head -12
titre "Verrou oublié : la commande est tuée net"
tofu -chdir=$B/alice apply -auto-approve -var version_donnees=tuee >/dev/null 2>&1 & PT=$!; sleep 3; kill -9 $PT; wait $PT 2>/dev/null
montrer "docker exec banc-tofu-s3 mc ls l/etats | awk '{print \$NF}'"
tofu -chdir=$B/bob plan > $B/bob.txt 2>&1; grep -E "^Error|ID: " $B/bob.txt
I=$(grep -E '^ +ID: ' $B/bob.txt | awk '{print $2}')
montrer "tofu -chdir=$B/bob force-unlock -force $I | head -2"
montrer "tofu -chdir=$B/bob plan | grep -E '$F'"
titre "Retrouver une ancienne version de l'état"
montrer "docker exec banc-tofu-s3 mc ls --versions l/etats/service-ia.tfstate | grep -vc tflock"
V=$(mc ls --versions --json l/etats/service-ia.tfstate | python3 -c "import sys,json;l=[json.loads(x) for x in sys.stdin if x.strip()];print(max((v for v in l if not v.get('isDeleteMarker') and v['key'].endswith('tfstate')),key=lambda v:v['lastModified'])['versionId'])")
montrer "docker exec banc-tofu-s3 mc rm l/etats/service-ia.tfstate"
montrer "tofu -chdir=$B/alice plan | grep -E '$F'"
mc cp --version-id "$V" l/etats/service-ia.tfstate l/etats/service-ia.tfstate >/dev/null; echo "[dernière version remise en place]"
montrer "tofu -chdir=$B/alice plan | grep -E '$F'"
titre "Nettoyage"; tofu -chdir=$B/bob destroy -auto-approve | grep 'Destroy complete'; docker volume rm banc-tofu-petit 2>/dev/null
true
