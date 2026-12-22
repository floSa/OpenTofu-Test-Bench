#!/usr/bin/env bash
# Chapitres 03 et 04 : créer, constater « rien à faire », modifier, détruire, recréer. Durées mesurées.
. "$(dirname "$0")/commun.sh"; set -e; libre
D=infra/local; A=http://127.0.0.1:18200
duree() { local t=$(date +%s%N); "$@"; echo "[durée : $(( ($(date +%s%N)-t)/100000000 ))  dixièmes de seconde]"; }
titre "Créer"; duree service/appliquer.sh $D | grep -E '^(Apply|Plan|docker|random|  # |adresse|\[dur)|plan accepté'
montrer "curl -s $A/sante"
montrer "curl -s -X POST '$A/question?texte=Quel+est+le+delai+de+livraison'"
montrer "curl -s $A/sante"
montrer "tofu -chdir=$D state list"
montrer "docker ps --filter name=banc-tofu- --format '{{.Names}}  {{.Image}}  {{.Status}}  {{.Ports}}'"
titre "Relancer sans rien changer"; duree service/appliquer.sh $D | grep -vE "Refreshing" | trier
titre "Modifier le modèle"
montrer "tofu -chdir=$D plan -var modele=faux-modele-2 | grep -E '^  #|^Plan|replace|forces|~ env'"
duree service/appliquer.sh $D -var modele=faux-modele-2 | grep -E '^(Apply|docker|random)|plan accepté'
montrer "curl -s $A/sante"
titre "Changer seulement la mémoire"
cp $D/main.tf /tmp/main.tf.$$; trap 'cp /tmp/main.tf.$$ '"$D/main.tf; rm -f /tmp/main.tf.$$" EXIT
python3 - <<'P'
p='infra/local/main.tf'; t=open(p).read(); i=t.rindex('= 512\n  memory_swap'); open(p,'w').write(t[:i]+'= 384'+t[i+5:])
P
montrer "tofu -chdir=$D plan -var modele=faux-modele-2 | grep -E '^  #|^Plan|memory'"
cp /tmp/main.tf.$$ $D/main.tf
titre "Détruire"
montrer "tofu -chdir=$D plan -destroy | grep -E '^  #|^Plan'"
duree service/appliquer.sh $D --detruire | grep -E '^(Apply|docker|random)|plan accepté'
montrer "docker ps -a --filter name=banc-tofu- -q | wc -l; docker volume ls -q --filter name=banc-tofu- | wc -l; docker network ls -q --filter name=banc-tofu- | wc -l"
titre "Recréer à l'identique"; duree service/appliquer.sh $D | grep -E '^(Apply|docker|random)|plan accepté'
montrer "curl -s $A/sante"
montrer "tofu -chdir=$D plan | tail -4"
