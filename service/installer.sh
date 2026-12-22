#!/usr/bin/env bash
# Télécharge OpenTofu dans donnees/outils, vérifie la signature et la somme de contrôle. Rien n'est installé sur le système.
set -euo pipefail
cd "$(dirname "$0")/.."
. banc-essai/communs/banc.env
CLE=E3E6E43D84CB852EADB0051D0C0AF313E5FD9F80   # empreinte de la clé publiée sur https://get.opentofu.org/opentofu.gpg
BASE="https://github.com/opentofu/opentofu/releases/download/v$VERSION"
ARCHIVE="tofu_${VERSION}_linux_amd64.tar.gz"; SOMMES="tofu_${VERSION}_SHA256SUMS"
D="$PWD/donnees/telechargement"; mkdir -p "$D" donnees/outils donnees/greffons
GPG="$(mktemp -d)"; trap 'rm -rf "$GPG"' EXIT
for f in "$ARCHIVE" "$SOMMES" "$SOMMES.gpgsig"; do curl -sSfL "$BASE/$f" -o "$D/$f"; done
curl -sSfL https://get.opentofu.org/opentofu.gpg -o "$D/opentofu.gpg"
gpg --homedir "$GPG" --quiet --import "$D/opentofu.gpg" 2>/dev/null
gpg --homedir "$GPG" --status-fd 1 --verify "$D/$SOMMES.gpgsig" "$D/$SOMMES" 2>/dev/null | grep -q "VALIDSIG $CLE" \
  || { echo "ÉCHEC : signature invalide" >&2; exit 1; }
echo "signature : valide ($CLE)"
(cd "$D" && sha256sum --ignore-missing -c "$SOMMES")
tar -xzf "$D/$ARCHIVE" -C donnees/outils tofu
service/tofu.sh version
