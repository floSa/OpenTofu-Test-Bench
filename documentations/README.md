# OpenTofu : manuel utilisateur

Ce manuel apprend à décrire une infrastructure dans des fichiers et à la créer, la modifier et la détruire par une commande. Il s'adresse à quelqu'un qui connaît Docker Compose et n'a jamais fait d'infrastructure par le code. Tout s'essaie sur son ordinateur, sans compte ni dépense.

| Version décrite | Date des essais | Machine d'essai |
|---|---|---|
| OpenTofu 1.13.13 | 24 décembre 2026 | AMD Ryzen 5 9600X, 32 Go, Windows 11 avec WSL2 |

## Partie 1 : manuel

| N° | Chapitre | Ce qu'on saura faire |
|---|---|---|
| 01 | [Découvrir OpenTofu](manuel/01-decouvrir-opentofu.md) | dire à quoi il sert, quand s'en passer, en quoi il diffère de Terraform |
| 02 | [Installer OpenTofu](manuel/02-installer-opentofu.md) | le télécharger et vérifier qu'il est authentique |
| 03 | [Créer un service complet](manuel/03-creer-un-service.md) | lancer une API, sa base, son réseau et son disque |
| 04 | [Modifier, détruire, recréer](manuel/04-modifier-detruire-recreer.md) | lire un plan |
| 05 | [Déployer ailleurs que chez soi](manuel/05-deployer-ailleurs.md) | décrire une machine louée en Europe et en prévoir le coût |
| 06 | [Les erreurs qui coûtent cher](manuel/06-erreurs-qui-coutent-cher.md) | éviter de perdre une base par un simple renommage |
| 07 | [Secrets et chiffrement](manuel/07-secrets-et-chiffrement.md) | protéger le fichier d'état |
| 08 | [Travailler à plusieurs](manuel/08-travailler-a-plusieurs.md) | partager l'état sans se marcher dessus |
| 09 | [Organiser](manuel/09-organiser.md) | modules, environnements, contrôle automatique |
| 10 | [Choix d'architecture](manuel/10-choix-d-architecture.md) | choisir entre Compose, OpenTofu, Ansible, Kubernetes et Pulumi |
| 11 | [En cas de problème](manuel/11-en-cas-de-probleme.md) | partir du message d'erreur |
| 12 | [Glossaire](manuel/12-glossaire.md) | retrouver un mot |

## Partie 2 : preuves et compléments

| Page | Contenu |
|---|---|
| [A1. Évaluation](annexes/A1-evaluation.md) | durées, ce que prouve chaque essai |
| [A2. Hébergeurs et coûts](annexes/A2-hebergeurs-et-couts.md) | prix relevés et calculs |
| [A6. Rapport d'essais](annexes/A6-rapport-d-essais.md) | pièges, non testé, sources |
| [Carte des commandes](annexes/carte-interface.md) | ce que le manuel couvre ou non |
| [Fiche technique](fiche-technique.md) | versions, ports, licences |

## Parcours conseillés

| Objectif | Lire |
|---|---|
| Comprendre l'idée en une heure | 01 à 04 |
| Préparer un premier déploiement | 05, 07, puis A2 |
| Préparer un entretien ou une décision | 06, 10 |
