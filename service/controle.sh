#!/usr/bin/env bash
# Contrôle automatique avant d'appliquer : forme, validité, tests simulés, garde-fou. Ne crée rien, ne demande aucun secret.
set -euo pipefail
cd "$(dirname "$0")/.."
T="$PWD/service/tofu.sh"
"$T" fmt -check -recursive infra && echo "forme : bonne"
for d in infra/local infra/hebergeur infra/modules/service-ia infra/environnements/essai infra/environnements/production; do
  "$T" -chdir="$d" init -input=false -backend=false -no-color >/dev/null
  "$T" -chdir="$d" validate -no-color >/dev/null && echo "valide : $d"
done
for d in infra/hebergeur infra/modules/service-ia; do "$T" -chdir="$d" test -no-color; done
python3 service/test_relire_plan.py
if git ls-files | grep -E '\.tfstate|\.tfplan$|\.tfvars$'; then echo "ÉCHEC : état, plan ou valeurs suivis par git" >&2; exit 1; fi
echo "contrôle réussi"
