#!/usr/bin/env bash
# Plan écrit dans un fichier, relu par relire_plan.py, puis ce plan précis est appliqué.
# Usage : service/appliquer.sh <dossier> [--detruire] [options de tofu plan]
set -euo pipefail
R="$(cd "$(dirname "$0")/.." && pwd)"; D="$1"; shift
GARDE=(); OPT=()
if [ "${1:-}" = --detruire ]; then shift; GARDE=(--destruction-acceptee); OPT=(-destroy); fi
T="$R/service/tofu.sh"
"$T" -chdir="$D" plan -no-color -input=false -out=controle.tfplan "${OPT[@]}" "$@"
"$T" -chdir="$D" show -json controle.tfplan | python3 "$R/service/relire_plan.py" "${GARDE[@]}" || { rm -f "$D/controle.tfplan"; exit 1; }
"$T" -chdir="$D" apply -no-color -input=false controle.tfplan
rm -f "$D/controle.tfplan"
