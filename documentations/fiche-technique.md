# Fiche technique

## Architecture du banc

| Élément | Rôle |
|---|---|
| `service/installer.sh`, `service/tofu.sh` | télécharger, vérifier et lancer le binaire du dépôt |
| `service/appliquer.sh` | plan enregistré, garde-fou, accord au clavier, application |
| `service/relire_plan.py` | garde-fou : préfixe `banc-tofu-`, destruction de données |
| `service/controle.sh` | contrôle automatique, sans secret et sans rien créer |
| `infra/local/` | API, base, réseau, volume par le fournisseur Docker |
| `infra/modules/`, `infra/environnements/` | le même service en module, deux environnements |
| `infra/hebergeur/` | machine, disque, pare-feu et premier démarrage chez Hetzner |
| `banc-essai/opentofu/` | essais numérotés et imitation de l'API Hetzner |

## Ports, tous sur 127.0.0.1

| Port | Usage |
|---|---|
| 18200 | service local, ou tunnel vers la machine louée |
| 18201, 18202 | environnements essai et production |
| 18205 | essai du premier démarrage |
| 18208 | imitation de l'API Hetzner |
| 18210 | PostgreSQL qui garde l'état partagé |
| 18211 | MinIO, essai de l'état dans un stockage S3 |

## Versions et licences

| Composant | Version | Licence |
|---|---|---|
| OpenTofu | 1.13.13 | MPL 2.0 |
| Fournisseur Docker (`kreuzwerker/docker`) | 4.7.0 | MPL 2.0 |
| Fournisseur Hetzner (`hetznercloud/hcloud`) | 1.72.0 | MPL 2.0 |
| Fournisseur Random (`hashicorp/random`) | 3.9.1 | MPL 2.0 |
| PostgreSQL | 17.12, empreinte figée | licence PostgreSQL |
| Python | image `python:3.12-slim`, empreinte figée | PSF |
| FastAPI, Uvicorn, Psycopg | 0.168.4, 0.58.0, 3.3.11 | MIT, BSD, LGPL |
| Ce dépôt | | MIT, Copyright (c) 2026 floSa |

PostgreSQL 17 et Python 3.12 ne sont pas les dernières versions : ces images étaient déjà sur la machine d'essai, partagée.

## Où sont les données

Tout ce qui est local et ignoré par git : `donnees/` (binaire, fournisseurs, copies d'essai), les fichiers `*.tfstate` et `.terraform/`.
