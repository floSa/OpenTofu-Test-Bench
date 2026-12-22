# À charger par les essais : `montrer <commande>` affiche la commande puis sa sortie, code de sortie compris.
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
export PATH="$PWD/donnees/outils:$PATH" TF_PLUGIN_CACHE_DIR="$PWD/donnees/greffons" TF_CLI_ARGS="-no-color" TF_IN_AUTOMATION=1
montrer() { echo; echo "\$ $*"; bash -c "$*" 2>&1; local c=$?; [ $c = 0 ] || echo "[code de sortie : $c]"; return 0; }
titre() { echo; echo "=== $* ($(date +%T))"; }
garde() { tofu -chdir="$1" show -json "$2" | python3 service/relire_plan.py --destruction-acceptee; }
libre() { [ "$(free -m | awk '/^Mem/{print $7}')" -gt 3000 ] || { echo "mémoire insuffisante"; exit 1; }; }
trier() { grep -vE '^\s*$|Refreshing state|Reading\.\.\.|Read complete'; }
