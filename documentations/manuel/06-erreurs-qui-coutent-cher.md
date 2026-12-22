# 06. Les erreurs qui coûtent cher

> Ce chapitre montre cinq erreurs provoquées exprès sur le service du chapitre 03, leurs dégâts réels et leur remède.
> **Point de départ** : le dossier du dépôt. Tous les essais ont lieu dans une copie, sur des ressources sans valeur.
> **Durée** : 30 minutes de lecture. **Avant** : chapitres 03 et 04.
> **Risque** : ne jamais reproduire ces gestes sur un service qui compte.

<!-- sans-capture : outil en ligne de commande -->

Pour tout rejouer (environ trois minutes, sorties raccourcies ci-dessous), détruire le service du chapitre 03, puis lancer l'essai :

```bash
service/appliquer.sh infra/local --detruire
```

```bash
bash banc-essai/opentofu/02_erreurs.sh
```

## Perdre le fichier d'état

Le service tourne. Le fichier `terraform.tfstate` est supprimé, rien d'autre.

```text
Plan: 7 to add, 0 to change, 0 to destroy.
```

OpenTofu ne cherche pas ce qui existe : il ne connaît que son état. Il croit partir de zéro. En appliquant quand même :

```text
Error: Unable to create network: network with name banc-tofu-reseau already exists
```

L'erreur visible n'est pas la plus grave. **Le volume, lui, n'a pas protesté** : Docker accepte de « créer » un volume qui existe déjà. Il figure désormais dans le nouvel état, et `plan -destroy` propose de le détruire, données comprises. Un nouveau mot de passe a aussi été tiré, que la base existante ne connaît pas.

**Remède avec une copie** : la remettre en place. Le plan suivant répond `No changes`, le service n'a rien vu.

**Remède sans copie** : redonner chaque objet à OpenTofu par un bloc `import`.

```hcl
import {
  to = docker_volume.donnees
  id = "banc-tofu-donnees"
}
```

Le résultat est imparfait : réseau et volume sont repris, mais les deux conteneurs et le mot de passe seraient **remplacés**, car le fournisseur ne retrouve pas tous leurs réglages. Lire ce plan avant d'appliquer, et le comparer à une remise en place de la copie : la différence justifie à elle seule une sauvegarde.

> **À retenir** : au premier travail sérieux, ranger l'état dans un stockage partagé qui garde les anciennes versions ([chapitre 08](08-travailler-a-plusieurs.md)).

## Modifier l'état à la main

**Quatre caractères changés** dans l'identifiant de l'API. Aucune alerte. OpenTofu conclut que l'API a disparu, et propose de la créer :

```text
Plan: 1 to add, 0 to change, 0 to destroy.
Error: Unable to create container: Conflict. The container name "/banc-tofu-api" is already in use
```

**Une virgule retirée**. Tout s'arrête, avec un titre trompeur :

```text
Error: Error acquiring the state lock
Error message: ... The state file could not be parsed as JSON
```

Le titre parle de verrou, la cause est plus bas. Désactiver le verrou, comme le suggère la suite du message, serait la mauvaise réponse.

**Remède** : ne jamais ouvrir ce fichier dans un éditeur. Pour renommer, un bloc `moved` (plus bas) ; pour oublier une ressource, un bloc `removed`. Un état chiffré refuse toute retouche ([chapitre 07](07-secrets-et-chiffrement.md)).

## Changer une ressource hors d'OpenTofu

| Geste fait à la main | Ce que dit le plan |
|---|---|
| `docker rm -f banc-tofu-api` | `1 to add` : l'API sera recréée. Appliquer répare tout, les questions sont là |
| `docker update --memory 256m --memory-swap 256m banc-tofu-api` | `memory = 256 -> 512` : le réglage à la main sera **annulé** |
| une table ajoutée dans la base | `No changes` |
| un conteneur ajouté à la main dans le même réseau | `No changes` |

Deux leçons. Une réparation d'urgence faite à la main sera effacée par le prochain qui applique : la reporter aussitôt dans les fichiers. Et `No changes` ne veut pas dire « tout va bien » : seulement « ce que je connais n'a pas bougé ». Un port ouvert ou une machine créés à la main dans la console restent invisibles.

**Remède** : `tofu plan -refresh-only` montre ces écarts seuls. Mieux, un plan automatique chaque nuit. Avec `-detailed-exitcode`, la commande rend le code 2 s'il y a un écart, 0 sinon.

## Renommer une ressource

C'est l'erreur la plus traître. On range ses fichiers : `docker_volume.donnees` devient `docker_volume.donnees_base`, et `docker_container.base` devient `docker_container.postgres`. Les noms dans Docker ne changent pas. Le service contient deux questions.

```text
  # docker_volume.donnees will be destroyed
  # (because docker_volume.donnees is not in configuration)
  # docker_volume.donnees_base will be created
Plan: 2 to add, 0 to change, 2 to destroy.
```

Pour OpenTofu, un nouveau nom est une nouvelle ressource, et l'ancienne n'a plus de raison d'être. Première tentative d'appliquer : une erreur, le nom du conteneur est encore pris. On relance, comme on le fait souvent :

```text
Apply complete! Resources: 2 added, 0 changed, 0 destroyed.
```

**La base est vide.** L'API répond « ok », le plan suivant dit `No changes`, tout est vert. Seul le compteur de questions, passé de 2 à 0, raconte la perte.

L'essai a été répété six fois de suite, avec six pertes. Lors d'un autre passage, sur une machine chargée, les données ont survécu : le nouveau conteneur avait pris le volume avant que l'ancien soit effacé, et Docker a refusé de supprimer un volume en service. OpenTofu mène plusieurs opérations de front et leur ordre n'est pas garanti. Une chance n'est pas une protection : le plan suivant proposait encore de détruire le volume.

Changer le nom **dans Docker** (`name = "banc-tofu-donnees-base"`) est pire : le volume est remplacé du premier coup, sans aucune erreur, et la base est vide. Le bloc `moved` n'y peut rien ; il faut copier les données. Le plan le dit par `# forces replacement`.

**Remède : un bloc `moved` par ressource renommée**, dans n'importe quel fichier `.tf` du dossier. Il annonce le changement de nom.

```hcl
moved {
  from = docker_volume.donnees
  to   = docker_volume.donnees_base
}

moved {
  from = docker_container.base
  to   = docker_container.postgres
}
```

```text
  # docker_container.base has moved to docker_container.postgres
  # docker_volume.donnees has moved to docker_volume.donnees_base
Plan: 0 to add, 0 to change, 0 to destroy.
```

**Les protections ne se valent pas.** Chacune a été essayée face au même renommage :

| Protection | Arrête `tofu destroy` | Arrête la perte par renommage |
|---|---|---|
| `prevent_destroy = true` | oui, le plan échoue | **non** : la protection disparaît avec l'ancien nom |
| `destroy = false` (OpenTofu 1.12 et suivants) | oui : la ressource est oubliée, pas effacée | oui : `1 to forget`, le contenu est intact |
| le garde-fou du dépôt, `relire_plan.py` | oui si l'on passe par `service/appliquer.sh`, sauf avec `--detruire` ; un `tofu destroy` tapé directement lui échappe | oui : `REFUSÉ docker_volume.donnees : destruction de données` |

Beaucoup de tutoriels s'arrêtent à `prevent_destroy`. Pour une base, préférer `destroy = false` **et** un contrôle automatique du plan, **et** une sauvegarde. Le réglage se place dans la ressource, à l'intérieur d'un bloc `lifecycle` :

```hcl
resource "docker_volume" "donnees" {
  name = "banc-tofu-donnees"
  lifecycle {
    destroy = false
  }
}
```

L'appliquer avant de renommer. Ensuite, supprimer le volume pour de bon se fait à la main.

## Appliquer un plan devenu vieux

Un plan est enregistré le matin. À midi, quelqu'un d'autre applique un changement. L'après-midi :

```text
Error: Saved plan is stale
```

OpenTofu refuse, et c'est heureux. C'est l'intérêt d'enregistrer le plan (`-out`) puis d'appliquer ce fichier : on applique exactement ce qui a été relu, ou rien.

## En résumé

1. Lire la dernière ligne du plan ; si elle contient « to destroy », lire chaque ligne qui en est la cause.
2. Une erreur pendant `apply` laisse un travail à moitié fait : refaire un plan et le **relire** avant de relancer.
3. L'état se sauvegarde comme une base de données.
4. Les données se sauvegardent à part, et la restauration s'essaie.

---
*Version décrite : OpenTofu 1.13.13, fournisseur Docker 4.7.0, essais du 24 décembre 2026. Détails et preuves : [rapport d'essais](../annexes/A6-rapport-d-essais.md).*
