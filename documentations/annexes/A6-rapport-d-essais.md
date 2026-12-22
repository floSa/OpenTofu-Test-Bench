# A6. Rapport d'essais

> **Objet** : méthode, pièges rencontrés, points non testés et sources.
> **Prérequis** : aucun.
> **Version décrite** : OpenTofu 1.13.13, essais du 24 décembre 2026.
> **Statut des informations** : **[Vérifié]** observé ici ; **[Source]** lu dans la documentation officielle ; **[Estimation]** calcul non mesuré ; **[À tester]** non vérifié.
> **Précautions** : les résultats bruts masquent les mots de passe d'essai et le nom de la machine.

La numérotation des annexes suit celle des autres bancs : A3 (automatiser), A4 (exploitation) et A5 (fonctionnement interne) n'existent pas ici, leurs sujets sont dans les chapitres 07 à 09 et la fiche technique.

## Sommaire

- [1. Méthode](#1-méthode)
- [2. Pièges](#2-pièges)
- [3. Non testé](#3-non-testé)
- [Dépannage](#dépannage)
- [Sources](#sources)

## 1. Méthode

Chaque essai est un script de `banc-essai/opentofu/`, qui affiche la commande puis sa sortie réelle. Certaines sorties sont filtrées pour ne garder que les lignes utiles ; le filtre est visible dans la commande. Les erreurs sont provoquées dans des copies, sous `donnees/`. Tous les objets Docker portent un nom en `banc-tofu-`, et la liste des conteneurs, volumes, réseaux et images de la machine est comparée avant et après.

## 2. Pièges

| N° | Symptôme | Cause | Remède | Chapitre | Statut |
|---|---|---|---|---|---|
| 1 | Un changement est proposé à chaque plan | `memory_swap` choisi par Docker | l'écrire | 04 | [Vérifié] |
| 2 | Base vide après un rangement des fichiers, tout est vert (six fois sur six ; l'ordre des opérations n'est pas garanti) | renommer, c'est détruire et recréer | bloc `moved`, `destroy = false`, garde-fou | 06 | [Vérifié] |
| 3 | `prevent_destroy` n'a rien empêché | la protection part avec l'ancien nom | `destroy = false` | 06 | [Vérifié] et [Source] |
| 4 | État perdu : le volume existant est repris sans un mot | Docker « crée » un volume déjà présent sans erreur | remettre une copie de l'état | 06 | [Vérifié] |
| 5 | `Error acquiring the state lock` sans que personne travaille | mauvaise phrase, ou état illisible | lire la fin du message | 07, 11 | [Vérifié] |
| 6 | Le mot de passe reste lisible après l'ajout du chiffrement | un `plan` ne réécrit pas l'état | faire un `apply` | 07 | [Vérifié] |
| 7 | Deux personnes croient posséder le même volume | deux états séparés | état partagé | 08 | [Vérifié] |
| 8 | `validate` réussit, le plan échoue | `validate` ne voit pas tout : `destroy` n'accepte pas de variable | toujours aller jusqu'au plan ou aux tests | 05 | [Vérifié] |
| 9 | La base ne démarre pas sur le disque monté | dossier parent illisible pour l'utilisateur `postgres` | monter le dossier des données lui-même | 05 | [Vérifié] pendant la mise au point |
| 10 | `delete_protection` arrête aussi OpenTofu, à l'inverse de la documentation du fournisseur | le code 1.72.0 ne lève pas le verrou du disque | retirer la protection à la main pour supprimer | 05 | [Vérifié] sur imitation et dans le code |
| 11 | `tofu destroy` se termine par une erreur alors qu'il a réussi | `destroy = false` laisse un objet | normal ; `-suppress-forget-errors` pour un script | 05, 11 | [Vérifié] |
| 12 | Après un redémarrage, base vide si le disque n'est pas encore monté | Docker démarre avant le disque et crée un dossier vide | Docker attend le disque (`RequiresMountsFor`), et le dossier absent est refusé | 05 | [À tester] sur une vraie machine |
| 13 | L'image de PostgreSQL disparaît pour les autres projets | une image gérée est supprimée avec le reste | `keep_locally = true` | 03 | [Source] ; la conservation est [Vérifié] |

## 3. Non testé

- Toute création chez un vrai hébergeur : compte, stock, démarrage puis redémarrage de la machine, montage du disque, tunnel SSH, facture [À tester].
- État partagé dans le stockage S3 d'un vrai hébergeur ; seul MinIO a été essayé, en local [À tester].
- Ressources « ephemeral », réglages « write-only », service de clés (KMS) [À tester].
- Contrôle automatique sur GitHub [À tester].
- Passage d'un projet de Terraform à OpenTofu, et l'inverse [À tester].
- Mise à jour d'un fournisseur ou d'OpenTofu sur un état existant [À tester].
- Sauvegarde et restauration du contenu de la base [À tester].

## Dépannage

Voir le [chapitre 11](../manuel/11-en-cas-de-probleme.md).

## Sources

Pages et fichiers lus le 24 décembre 2026.

| Sujet | Source |
|---|---|
| Versions et signature d'OpenTofu | <https://github.com/opentofu/opentofu/releases/tag/v1.13.13>, <https://get.opentofu.org/opentofu.gpg> |
| Licence de Terraform (IBM, BSL 1.1, quatre ans, usage interne) | <https://github.com/hashicorp/terraform/blob/main/LICENSE>, <https://www.hashicorp.com/en/bsl> |
| Licence d'OpenTofu | <https://github.com/opentofu/opentofu/blob/main/LICENSE> |
| OpenTofu à la CNCF, niveau « sandbox », 23 avril 2025 | <https://github.com/cncf/landscape/blob/master/landscape.yml> |
| Nouveautés d'OpenTofu : chiffrement (1.7), « ephemeral » (1.11), `destroy` et `prevent_destroy` variable (1.12) | <https://opentofu.org/docs/v1.7/intro/whats-new/>, <https://opentofu.org/docs/v1.11/intro/whats-new/>, <https://github.com/opentofu/opentofu/blob/v1.12/CHANGELOG.md> |
| Nouveautés de Terraform : `query` (1.14), `destroy = false` (1.16), `policy` (1.17), « ephemeral » (1.10), « write-only » (1.11) | <https://github.com/hashicorp/terraform/blob/v1.17/CHANGELOG.md> et les versions précédentes |
| État de Terraform en clair en local | <https://developer.hashicorp.com/terraform/language/state/sensitive-data> |
| Chiffrement de l'état | <https://opentofu.org/docs/language/state/encryption/> |
| Limite de `prevent_destroy`, réglage `destroy` | <https://opentofu.org/docs/language/resources/behavior/> |
| État dans PostgreSQL, verrou | <https://opentofu.org/docs/language/settings/backends/pg/> |
| Fournisseur Hetzner, protection | <https://github.com/hetznercloud/terraform-provider-hcloud/tree/v1.72.0> |
| Pulumi : langages, licence, état | <https://www.pulumi.com/docs/iac/comparisons/opentofu/> |
| Ansible, Kubernetes | <https://docs.ansible.com/>, <https://kubernetes.io/docs/> |
| Prix | [annexe A2](A2-hebergeurs-et-couts.md#sources) |
