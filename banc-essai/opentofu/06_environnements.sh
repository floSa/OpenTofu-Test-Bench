#!/usr/bin/env bash
# Chapitre 09 : un module, deux environnements séparés ; en détruire un ne touche pas l'autre.
. "$(dirname "$0")/commun.sh"; libre
F='^Apply|plan accepté|REFUSÉ|plan refusé|^  (create|delete|update)'
E=infra/environnements
titre "Créer les deux environnements"
for e in essai production; do tofu -chdir=$E/$e init -input=false >/dev/null; montrer "service/appliquer.sh $E/$e | grep -E '$F'"; done
montrer "docker ps --filter name=banc-tofu- --format '{{.Names}}  {{.Ports}}' | sort"
montrer "curl -s http://127.0.0.1:18201/sante; echo; curl -s http://127.0.0.1:18202/sante"
montrer "docker inspect -f '{{.Name}} {{.HostConfig.Memory}}' banc-tofu-essai-api banc-tofu-production-api"
curl -s -o /dev/null -X POST 'http://127.0.0.1:18202/question?texte=client'
titre "Le garde-fou refuse de détruire des données sans accord explicite"
tofu -chdir=$E/production plan -destroy -out=d.tfplan >/dev/null
montrer "tofu -chdir=$E/production show -json d.tfplan | python3 service/relire_plan.py"; rm -f $E/production/d.tfplan
titre "Détruire l'essai, la production ne bouge pas"
montrer "service/appliquer.sh $E/essai --detruire | grep -E '$F'"
montrer "docker ps --filter name=banc-tofu- --format '{{.Names}}' | sort"
montrer "curl -s http://127.0.0.1:18202/sante"
montrer "tofu -chdir=$E/production plan | grep -E '^No changes|^Plan'"
titre "Nettoyage"; service/appliquer.sh $E/production --detruire | grep -E '^Apply'
