#!/usr/bin/env bash
# Chapitre 09 : le contrôle automatique, ses refus, et l'absence de restes sur la machine.
. "$(dirname "$0")/commun.sh"
titre "1. Contrôle complet"; t=$(date +%s%N); montrer "service/controle.sh"; echo "[durée : $(( ($(date +%s%N)-t)/1000000 )) ms]"
titre "2. Il s'arrête sur une faute (copie du dépôt)"
rm -rf donnees/faute; mkdir -p donnees/faute; git archive HEAD service infra | tar -x -C donnees/faute; cp service/*.sh donnees/faute/service/
mkdir -p donnees/faute/donnees; ln -s "$PWD/donnees/outils" "$PWD/donnees/greffons" donnees/faute/donnees/
sed -i 's/name = "banc-tofu-reseau"/nom = "banc-tofu-reseau"/' donnees/faute/infra/local/main.tf
montrer "donnees/faute/service/controle.sh 2>&1 | head -12; exit \${PIPESTATUS[0]}"
titre "3. validate accepte ce que le plan refuse"
cp donnees/faute/infra/hebergeur/main.tf donnees/faute/main.sauve
sed -i 's/destroy = false/destroy = var.nom == "x"/' donnees/faute/infra/hebergeur/main.tf
tofu -chdir=donnees/faute/infra/hebergeur init -input=false >/dev/null
montrer "tofu -chdir=donnees/faute/infra/hebergeur validate"
montrer "tofu -chdir=donnees/faute/infra/hebergeur test 2>&1 | sed -n '2,9p'"
titre "4. Restes sur la machine"
for g in "ps -a --format {{.Names}}" "volume ls -q" "network ls --format {{.Name}}" "images --format {{.Repository}}:{{.Tag}}"; do echo "docker $g : $(docker $g | grep -c banc-tofu-) objet(s) banc-tofu-"; done
