# 07. Les secrets et le chiffrement de l'état

> Ce chapitre montre où finissent les mots de passe, et comment chiffrer l'état.
> **Point de départ** : le dossier du dépôt, l'alias `tofu` défini, et le service du chapitre 03 en marche. S'il a été détruit : `service/appliquer.sh infra/local`.
> **Durée** : 20 minutes. **Avant** : chapitre 06.
> **Risque** : une fois l'état chiffré, perdre la phrase de passe revient à perdre l'état.

<!-- sans-capture : outil en ligne de commande -->

## Masqué à l'écran, en clair dans le fichier

À l'écran, le mot de passe de la base est caché :

```bash
tofu -chdir=infra/local state show random_password.base
```

```text
    result      = (sensitive value)
```

Dans `terraform.tfstate`, il est écrit en toutes lettres, sur trois lignes : le mot de passe lui-même, et les variables des deux conteneurs. Le fichier est lisible par tous les utilisateurs de la machine (`-rw-r--r--`). Un plan enregistré par `-out` le contient aussi.

`sensitive` veut dire « ne pas afficher », pas « protéger ». Conséquences :

- l'état et les plans ne vont jamais dans git (le `.gitignore` du dépôt les exclut) ;
- qui peut lire l'état peut lire tous les secrets : c'est un droit d'accès à la production ;
- joindre un plan enregistré à un message ou le garder dans un outil de contrôle automatique revient à y joindre les mots de passe.

## Trois réponses, de la meilleure à la moins bonne

| Réponse | Comment | Limite |
|---|---|---|
| Le secret n'entre jamais dans OpenTofu | la machine le fabrique elle-même ([chapitre 05](05-deployer-ailleurs.md#quatre-choix-de-conception)), ou l'application le lit dans un coffre | demande un peu plus de travail |
| Le secret passe sans être noté | ressources « ephemeral » et réglages « write-only », depuis la version 1.11 | le fournisseur doit les proposer pour la ressource voulue ; non essayé ici |
| L'état entier est chiffré | ci-dessous | la phrase de passe devient le secret à garder |

## Chiffrer l'état

**Étape 1. Choisir une phrase de passe et la ranger d'abord**
Seize caractères au moins, sinon OpenTofu refuse. L'enregistrer dans un gestionnaire de mots de passe **avant** de chiffrer. La donner ensuite sans l'afficher : lancer la commande, taper la phrase, puis Entrée. Rien n'apparaît, c'est normal.

```bash
read -rs TF_VAR_phrase && export TF_VAR_phrase
```

**Étape 2. Ajouter un fichier `chiffrement.tf`** dans le dossier voulu, par exemple `infra/local/` :

```hcl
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
```

Le bloc `fallback` autorise à lire l'ancien état, encore en clair.

**Étape 3. Appliquer, même sans changement**

```bash
tofu -chdir=infra/local apply
```

*Résultat* : `No changes`, mais le fichier a été réécrit, chiffré. Un simple `plan` ne suffit pas : l'essai montre que le mot de passe est encore lisible après lui.

**Étape 4. Fermer la porte**
Retirer le bloc `fallback` et la ligne `method "unencrypted"`, puis ajouter `enforced = true` dans `state`. Désormais, un état en clair est refusé.

**Étape 5. Revenir en arrière, à la fin de l'exercice**
Tant que `chiffrement.tf` est là, chaque commande demande la phrase. Pour finir proprement :

```bash
service/appliquer.sh infra/local --detruire
```

```bash
rm infra/local/chiffrement.tf infra/local/terraform.tfstate*
```

Effacer l'état n'est sans danger que parce que tout vient d'être détruit.

**Sur un vrai projet : effacer les anciennes copies**
Chiffrer aujourd'hui ne protège pas les copies d'hier : sauvegardes, pièces jointes, historique git. Si l'une d'elles a circulé, changer les mots de passe.

## Ce que l'essai a montré

| Situation | Résultat |
|---|---|
| Mauvaise phrase, ou phrase perdue | rien ne marche : `cipher: message authentication failed` |
| Un seul caractère changé dans l'état chiffré | refusé, même message |
| Phrase de moins de 16 caractères | `passphrase is too short` |

Attention au titre des deux premiers messages : `Error acquiring the state lock`, puis une suggestion de désactiver le verrou. La vraie cause est la ligne qui parle de `decryption failed`. Vérifier d'abord la phrase de passe.

## Ce que le chiffrement ne fait pas

Il protège le fichier, pas la personne : quiconque lance `tofu` avec la phrase peut lire les secrets (`tofu output`, `tofu show -json`). Il n'empêche ni la perte du fichier, ni le retour à une vieille version. À plusieurs, un service de clés (KMS) remplace la phrase partagée ; non essayé ici.

---
*Version décrite : OpenTofu 1.13.13, essais du 24 décembre 2026. Détails et preuves : [rapport d'essais](../annexes/A6-rapport-d-essais.md).*
