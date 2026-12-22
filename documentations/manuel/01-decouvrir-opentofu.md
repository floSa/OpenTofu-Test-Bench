# 01. Découvrir OpenTofu

> Ce chapitre explique à quoi sert OpenTofu, quand s'en passer, et ce qui le sépare de Terraform.
> **Point de départ** : aucun. Connaître un peu Docker Compose aide.
> **Durée** : 10 minutes. **Avant** : rien.

## Le problème

Un service qui marche sur son ordinateur doit un jour tourner ailleurs. Chez un hébergeur, il faut alors louer une machine, ouvrir un port, fermer les autres, ajouter un disque, déposer une clé d'accès. À la souris, cela prend une demi-heure. Trois mois plus tard, personne ne sait plus exactement ce qui a été cliqué, et refaire la même chose pour un second client demande de tout deviner.

OpenTofu règle ce problème. On **écrit** ce que l'on veut dans des fichiers : « une machine de telle taille, un disque de 10 Go, un seul port ouvert ». Puis une commande compare ces fichiers à ce qui existe, **annonce** ce qu'elle va faire, et le fait. Une autre commande détruit tout. Ces fichiers se relisent, se corrigent et se rejouent : c'est l'« infrastructure par le code ».

## Ce que Docker Compose ne sait pas faire

Docker Compose décrit des conteneurs **sur une machine qui existe déjà**. OpenTofu commence avant.

| Besoin | Docker Compose | OpenTofu |
|---|---|---|
| Lancer une API et sa base sur une machine | oui, très bien | possible, mais plus lourd |
| Créer la machine, son disque, son pare-feu | non | oui |
| Réunir dans un même plan un hébergeur, un nom de domaine et un dépôt de code | non | oui, chacun par un greffon appelé « fournisseur » |
| Montrer ce qui va changer avant de le faire | en partie (`--dry-run`) | oui, c'est le cœur de l'outil : le « plan » |
| Se souvenir de ce qu'il a créé pour le détruire proprement | par des étiquettes sur les conteneurs | par un « fichier d'état » |
| Relancer un conteneur tombé | oui (par Docker) | non : il agit seulement quand on le lance |

Les deux se complètent. Dans le [chapitre 05](05-deployer-ailleurs.md), OpenTofu crée la machine et Compose lance le service dessus.

## Quand OpenTofu est de trop

- Tout tourne sur un seul ordinateur, déjà installé : Docker Compose suffit.
- Une seule machine louée, créée une fois, jamais recréée : une page de notes peut suffire. OpenTofu devient utile à la deuxième machine, au deuxième client, ou le jour où il faut prouver ce qui est en place.
- L'essai dure une heure et sera jeté.
- Personne ne gardera le fichier d'état : un état perdu coûte plus cher que des clics ([chapitre 06](06-erreurs-qui-coutent-cher.md)).

## Les cinq mots à connaître

| Mot | Sens |
|---|---|
| Ressource | une chose à créer : une machine, un disque, un conteneur, un mot de passe |
| Fournisseur | le greffon qui sait parler à un système : Docker, Hetzner, OVHcloud, GitHub |
| Plan | la liste de ce qui va être créé, modifié ou détruit, affichée **avant** d'agir |
| Appliquer | exécuter le plan |
| État | le fichier où OpenTofu note ce qu'il a créé, avec les identifiants réels |

```mermaid
flowchart LR
  F[Fichiers .tf : ce qui est voulu] --> P[Plan]
  E[État : ce qui a été créé] --> P
  R[Réalité : Docker, hébergeur] --> P
  P -->|relire, puis appliquer| R
  P --> E
```

## OpenTofu ou Terraform

Terraform est l'outil d'origine. En août 2023, son éditeur HashiCorp, racheté depuis par IBM, a quitté la licence libre à partir de la version 1.6. OpenTofu est la suite libre, partie de Terraform 1.5 et portée par la Linux Foundation. Les fichiers se ressemblent presque mot pour mot : apprendre l'un, c'est apprendre l'autre. Les offres d'emploi écrivent le plus souvent « Terraform ».

| Point | OpenTofu 1.13 | Terraform 1.17 |
|---|---|---|
| Licence | MPL 2.0 (Mozilla Public License), libre | BSL 1.1 (Business Source License) : le code est lisible, mais pas libre |
| Usage interne en entreprise | autorisé | autorisé |
| Vendre un produit concurrent des offres payantes d'IBM | autorisé | interdit ; chaque version redevient libre (MPL 2.0) au bout de quatre ans |
| Qui décide | une fondation | une entreprise |
| Chiffrer le fichier d'état avant de l'enregistrer | intégré depuis la 1.7 | selon le lieu de stockage ; en local, le fichier est en clair |
| Oublier une ressource sans la détruire, par un réglage de la ressource (`destroy = false`) | depuis la 1.12 | par un bloc `removed` |
| Règles de contrôle intégrées, recherche de ressources existantes | non | oui (`policy` depuis la 1.17, `query` depuis la 1.14) |
| Secrets qui ne passent jamais par l'état | depuis la 1.11 | depuis les 1.10 et 1.11 |

Pour quelqu'un qui installe des services pour lui ou pour ses clients, la licence de Terraform n'interdit rien de courant. Les deux raisons solides de choisir OpenTofu sont le chiffrement de l'état et l'indépendance vis-à-vis d'un éditeur. La raison solide de choisir Terraform est un client qui l'utilise déjà, avec son service payant. Les deux outils s'éloignent à chaque version : mieux vaut choisir au départ que compter sur un aller-retour.

## Quelle machine

Un Linux, ou Windows 11 avec WSL2 (le Linux intégré à Windows). OpenTofu est un seul fichier ; les exemples de ce manuel demandent Docker, 1 Go de mémoire libre et environ 1 Go de disque.

---
*Version décrite : OpenTofu 1.13.13, essais du 24 décembre 2026. Sources des licences et des dates : [rapport d'essais](../annexes/A6-rapport-d-essais.md#sources).*
