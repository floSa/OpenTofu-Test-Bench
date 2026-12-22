#!/usr/bin/env bash
# Plan écrit dans un fichier, relu par relire_plan.py puis par la personne au clavier, et ce plan précis est appliqué.
# Sans clavier (contrôle automatique) ou avec TF_IN_AUTOMATION, la question n'est pas posée.
# Usage : service/appliquer.sh <dossier> [--detruire] [options de tofu plan]
set -euo pipefail
R="$(cd "$(dirname "$0")/.." && pwd)"; D="$1"; shift
GARDE=(); OPT=()
if [ "${1:-}" = --detruire ]; then shift; GARDE=(--destruction-acceptee); OPT=(-destroy); fi
T="$R/service/tofu.sh"
"$T" -chdir="$D" plan -no-color -input=false -out=controle.tfplan "${OPT[@]}" "$@"
"$T" -chdir="$D" show -json controle.tfplan | python3 "$R/service/relire_plan.py" "${GARDE[@]}" || { rm -f "$D/controle.tfplan"; exit 1; }
if [ -t 0 ] && [ -z "${TF_IN_AUTOMATION:-}" ]; then
  read -rp "Plan relu ? Taper « oui » pour l'appliquer : " R1
  [ "$R1" = oui ] || { echo "rien n'est appliqué"; rm -f "$D/controle.tfplan"; exit 1; }
fi
"$T" -chdir="$D" apply -no-color -input=false controle.tfplan
rm -f "$D/controle.tfplan"
