# OpenTofu : banc d'essai et manuel utilisateur

**OpenTofu crée des machines, des disques, des réseaux et des conteneurs à partir de fichiers, et annonce ce qu'il va faire avant de le faire.** C'est la suite libre de Terraform. Ce dépôt l'essaie sans compte ni dépense et explique comment s'en servir.

Commencer par le **[manuel utilisateur](documentations/README.md)**. Le chapitre central est [Déployer un service IA ailleurs que chez soi](documentations/manuel/05-deployer-ailleurs.md).

![OpenTofu](https://img.shields.io/badge/opentofu-1.13.13-informational)
![Docker](https://img.shields.io/badge/docker-29-2496ED)
![Licence](https://img.shields.io/badge/licence-MIT-green)

```text
OpenTofu-Test-Bench/
├── service/            installer OpenTofu, appliquer un plan relu, contrôler
├── infra/              les fichiers : service local, module, environnements, hébergeur
├── banc-essai/         essais rejouables et résultats bruts
└── documentations/     manuel (12 chapitres), annexes, fiche technique
```

## Lancer

Il faut Linux ou WSL2, Docker, `curl`, `gpg` et `python3`.

```bash
service/installer.sh
```

```bash
service/tofu.sh -chdir=infra/local init
```

```bash
service/appliquer.sh infra/local
```

L'API répond sur `http://127.0.0.1:18200/sante`. Tout détruire, données comprises :

```bash
service/appliquer.sh infra/local --detruire
```

## Contrôler et rejouer les essais

```bash
service/controle.sh
```

La liste des essais est dans [banc-essai](banc-essai/README.md).

## Résultats

| Question | Réponse mesurée |
|---|---|
| Créer une API, sa base, un réseau et un disque | 12 secondes, images déjà présentes |
| Renommer la base dans les fichiers, sans précaution | données perdues six fois sur six, et tout reste au vert |
| `prevent_destroy` protège-t-il de ce renommage ? | non ; `destroy = false`, oui |
| Le mot de passe est-il lisible dans l'état ? | oui, en clair, tant que l'état n'est pas chiffré |
| Une machine louée, 2 processeurs et 4 Go | 5,99 € hors taxes par mois au tarif relevé, stock non garanti |

Rien n'a été créé chez un hébergeur : le chapitre 05 dit ce qui a été vérifié sans compte. Détail : [annexe A1](documentations/annexes/A1-evaluation.md), [rapport](documentations/rapport.md).
