#!/usr/bin/env bash
# Chapitre 07 : l'état en clair, puis chiffré ; mauvaise phrase de passe ; retouche à la main ; repli.
. "$(dirname "$0")/commun.sh"
rm -rf donnees/chiffrement; cp -r banc-essai/opentofu/petit donnees/chiffrement; D=donnees/chiffrement; E=$D/terraform.tfstate
tofu -chdir=$D init -input=false >/dev/null
F='^No changes|^Plan|^Apply|Error|│|passphrase|decrypt'
secret() { python3 - "$1" <<'P'
import json,sys
d=json.load(open(sys.argv[1]))
print(next(i["attributes"]["result"] for r in d["resources"] if r["type"]=="random_password" for i in r["instances"]))
P
}
titre "1. Sans chiffrement"
tofu -chdir=$D apply -auto-approve -input=false | grep -E '^Apply'; S=$(secret $E)
echo "mot de passe trouvé en clair dans l'état : $(grep -c "$S" $E) ligne(s)"
titre "2. Chiffrer un état qui existe"
export TF_VAR_phrase="phrase-d-essai-sans-valeur"
cat > $D/chiffrement.tf <<'T'
variable "phrase" {
  type      = string
  sensitive = true
}

terraform {
  encryption {
    key_provider "pbkdf2" "phrase" {
      passphrase = var.phrase
    }
    method "aes_gcm" "defaut" {
      keys = key_provider.pbkdf2.phrase
    }
    method "unencrypted" "avant" {}

    state {
      method = method.aes_gcm.defaut
      fallback {
        method = method.unencrypted.avant
      }
    }
    plan {
      method   = method.aes_gcm.defaut
      enforced = true
    }
  }
}
T
montrer "tofu -chdir=$D plan | grep -E '$F'"
echo "après un plan seul, mot de passe en clair : $(grep -c "$S" $E) ligne(s)"
montrer "tofu -chdir=$D apply -auto-approve | grep -E '$F'"
echo "après apply sans changement, mot de passe en clair : $(grep -c "$S" $E) ligne(s)"
montrer "head -c 300 $E"
echo; echo "dans la copie terraform.tfstate.backup : $(grep -c "$S" $E.backup 2>/dev/null) ligne(s)"
titre "3. Retirer le repli : seul un état chiffré est accepté"
python3 - $D/chiffrement.tf <<'P'
import sys
p=sys.argv[1]; t=open(p).read()
t=t.replace('    method "unencrypted" "avant" {}\n','').replace('      fallback {\n        method = method.unencrypted.avant\n      }\n','      enforced = true\n')
open(p,'w').write(t)
P
montrer "tofu -chdir=$D plan | grep -E '$F'"
titre "4. Mauvaise phrase de passe, ou phrase perdue"
montrer "TF_VAR_phrase=une-autre-phrase-de-passe tofu -chdir=$D plan"
titre "5. Phrase trop courte"
montrer "TF_VAR_phrase=court tofu -chdir=$D plan"
titre "6. État chiffré retouché à la main"
cp $E donnees/chiffrement/sain.json
python3 - $E <<'P'
import json,sys
p=sys.argv[1]; d=json.load(open(p)); s=d["encrypted_data"]; i=len(s)//2
d["encrypted_data"]=s[:i]+("A" if s[i]!="A" else "B")+s[i+1:]; json.dump(d,open(p,"w"))
P
montrer "tofu -chdir=$D plan"
cp donnees/chiffrement/sain.json $E
titre "Nettoyage"; tofu -chdir=$D destroy -auto-approve | grep -E 'Destroy complete'
