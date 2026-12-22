# 08. Travailler à plusieurs

> Ce chapitre montre ce qui arrive quand deux personnes pilotent la même infrastructure, et comment l'éviter.
> **Point de départ** : le dossier du dépôt.
> **Durée** : 15 minutes. **Avant** : chapitres 06 et 07.

<!-- sans-capture : outil en ligne de commande -->

« À plusieurs » commence tôt : deux ordinateurs, ou un ordinateur et un contrôle automatique, suffisent.

Pour rejouer les essais (environ une minute) :

```bash
bash banc-essai/opentofu/04_a_deux.sh
```

## Chacun son fichier d'état : le piège

Alice et Bob ont copié le même dossier depuis git. L'état n'y est pas, puisqu'il contient des secrets. Alice crée. Puis :

1. Bob demande un plan : `3 to add`. Pour lui, rien n'existe.
2. Bob applique : `3 added`. **Aucune erreur.** Il n'y a pourtant qu'un seul volume : chacun croit le posséder.
3. Bob range derrière lui : `Destroy complete!`
4. Alice demande un plan : son volume a disparu.

Le verrou n'a rien empêché : il protège un **fichier d'état**, et il y en avait deux.

## Un seul état, partagé

L'état se range alors dans un stockage commun, appelé « backend ». L'essai utilise PostgreSQL, sur `127.0.0.1`. Le script s'occupe de tout ; voici ce qu'il met en place. Dans un fichier `backend.tf` du dossier :

```hcl
terraform {
  backend "pg" {}
}
```

L'adresse vient de la variable `PG_CONN_STR` (par exemple `postgres://postgres@127.0.0.1:18210/postgres?sslmode=disable`), et le mot de passe de `PGPASSWORD` : rien dans les fichiers. Si un état local existe déjà, `tofu init -migrate-state` propose de le déplacer. Après l'essai, le plan de Bob dit `No changes`, mais une copie lisible de l'ancien état reste sur l'ordinateur d'Alice, dans `terraform.tfstate.backup` : la supprimer une fois le déplacement vérifié. Après `tofu init` chez chacun, Alice crée, et Bob demande un plan : `No changes`. Il n'y a plus de `terraform.tfstate` sur les ordinateurs.

## Deux applications au même moment

Alice applique. Trois secondes plus tard, Bob aussi :

```text
Error: Error acquiring the state lock
Error message: Workspace is already locked: default
Lock Info:
  Operation: OperationTypeApply
  Who:       personne@machine
```

Le message dit qui travaille et depuis quand. La bonne réaction est d'attendre. OpenTofu sait le faire seul :

```bash
tofu -chdir=<dossier> apply -lock-timeout=60s
```

*Résultat* : Bob attend la fin d'Alice, puis passe. Les deux changements sont faits, l'un après l'autre.

Ne pas utiliser `-lock=false`, que le message mentionne : c'est renoncer à la seule protection.

## Où ranger l'état

| Lieu | Verrou | Anciennes versions | Pour qui |
|---|---|---|---|
| Fichier local | entre deux commandes du même dossier | non (une seule copie, `.backup`) | apprendre, seul, sur un seul ordinateur |
| PostgreSQL | oui, essayé ici | non : à sauvegarder soi-même | une base déjà exploitée et sauvegardée |
| Stockage de fichiers compatible S3 (le format d'Amazon, repris par la plupart des hébergeurs) | oui, avec `use_lockfile = true`, si l'hébergeur accepte les écritures conditionnelles | oui, si le « versioning » est activé | le choix courant chez un hébergeur ; essayé ici avec MinIO, en local |
| Service spécialisé payant | oui | oui | une équipe qui veut aussi des droits et un historique |

L'essai du stockage S3 (`bash banc-essai/opentofu/10_etat_s3.sh`) donne trois résultats :

- deux applications lancées à la même seconde, cinq fois de suite : une seule passe à chaque fois, l'autre est refusée ;
- une commande tuée net laisse son verrou derrière elle. S'assurer que personne ne travaille, puis `tofu -chdir=<dossier> force-unlock <ID>`, avec l'identifiant affiché dans le message ;
- l'état effacé par erreur se retrouve : remettre l'ancienne version suffit, et OpenTofu reconnaît de nouveau ses ressources.

La configuration complète, à adapter à son hébergeur, est écrite dans ce script. Les clés passent par `AWS_ACCESS_KEY_ID` et `AWS_SECRET_ACCESS_KEY`, même hors d'Amazon.

Trois règles :

- l'état partagé n'est pas chiffré pour autant : dans PostgreSQL, l'essai l'a relu en clair. Garder le chiffrement du [chapitre 07](07-secrets-et-chiffrement.md) ;
- ne pas ranger l'état sur l'infrastructure qu'il décrit : la perdre ferait perdre les deux ;
- avant de se fier au verrou d'un stockage compatible S3, le vérifier soi-même avec deux `apply` en même temps.

---
*Version décrite : OpenTofu 1.13.13, essais du 24 décembre 2026. Détails et preuves : [rapport d'essais](../annexes/A6-rapport-d-essais.md).*
