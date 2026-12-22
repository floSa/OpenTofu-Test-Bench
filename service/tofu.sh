#!/usr/bin/env bash
# Lance le binaire du dépôt. Les fournisseurs téléchargés sont partagés entre les dossiers (donnees/greffons).
R="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export TF_PLUGIN_CACHE_DIR="$R/donnees/greffons"
exec "$R/donnees/outils/tofu" "$@"
