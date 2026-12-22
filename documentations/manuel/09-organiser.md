# 09. Organiser : modules, environnements, contrôle automatique

> Ce chapitre range l'infrastructure pour qu'elle serve à deux endroits sans copier-coller, et la fait contrôler par une machine.
> **Point de départ** : le dossier du dépôt, l'alias `tofu` défini.
> **Durée** : 25 minutes. **Avant** : chapitres 03 à 06.

<!-- sans-capture : outil en ligne de commande -->

## Le rangement

```text
infra/
├── app/                     le code de l'API et son Dockerfile
├── local/                   le premier service, tout dans un dossier (chapitre 03)
├── modules/service-ia/      le même service, réutilisable
├── environnements/
│   ├── essai/               appelle le module, petite mémoire, modèle nouveau
│   └── production/          appelle le module, plus de mémoire, modèle éprouvé
└── hebergeur/               la machine louée (chapitre 05)
```

## Un module : une recette avec des réglages

Un module est un dossier de fichiers `.tf` que l'on appelle depuis un autre, comme une fonction en Python : des paramètres (`variables.tf`), un résultat (`outputs.tf`). Le fichier de l'environnement d'essai tient en quelques lignes :

```hcl
module "service" {
  source  = "../../modules/service-ia"
  nom     = "banc-tofu-essai"
  modele  = "faux-modele-2"
  port    = 18201
  memoire = 256
}
```

Faire un module à la **deuxième** utilisation, pas avant. Avec un seul appelant, il ajoute un étage à lire pour rien. Attention aussi au passage : déplacer une ressource existante dans un module change son nom complet. Sans bloc `moved`, c'est la perte de données du [chapitre 06](06-erreurs-qui-coutent-cher.md#renommer-une-ressource).

## Deux environnements

**Étape 1. Créer les deux**
L'API est construite puis lancée deux fois ; compter environ 1 Go de mémoire au plus.

```bash
tofu -chdir=infra/environnements/essai init
```

```bash
service/appliquer.sh infra/environnements/essai
```

```bash
tofu -chdir=infra/environnements/production init
```

```bash
service/appliquer.sh infra/environnements/production
```

*Résultat* : `http://127.0.0.1:18201/sante` annonce `faux-modele-2`, `http://127.0.0.1:18202/sante` annonce `faux-modele-1`.

**Étape 2. Donner une question à la production, puis détruire l'essai**

```bash
curl -X POST 'http://127.0.0.1:18202/question?texte=bonjour'
```

```bash
service/appliquer.sh infra/environnements/essai --detruire
```

*Résultat* : sept ressources détruites. `curl http://127.0.0.1:18202/sante` répond toujours, avec `"questions":1`, et le plan de la production dit `No changes`.

**Étape 3. Détruire aussi la production**, à la fin de l'exercice :

```bash
service/appliquer.sh infra/environnements/production --detruire
```

**Pourquoi un dossier par environnement ?** Chaque dossier a son propre état. Une erreur dans l'essai ne peut pas atteindre la production, et les clés d'accès peuvent être différentes. OpenTofu propose aussi les « workspaces » : un seul dossier, plusieurs états, un environnement courant que l'on change par une commande. C'est plus court à écrire, mais rien à l'écran ne rappelle où l'on se trouve au moment de détruire.

## Le contrôle automatique

```bash
service/controle.sh
```

Le script ne crée rien et n'a besoin d'aucun secret. Il s'arrête à la première erreur.

| Contrôle | Ce qu'il attrape |
|---|---|
| `tofu fmt -check` | une mise en forme différente, donc des comparaisons illisibles |
| `tofu validate` | une faute d'écriture, un nom inconnu |
| `tofu test`, fournisseurs simulés | une règle cassée : port ouvert au réseau, base exposée, mauvais pays |
| test du garde-fou | un contrôle du plan qui ne refuserait plus rien |
| recherche dans git | un état, un plan ou un fichier de valeurs enregistré par mégarde |

*Résultat* : `contrôle réussi`, en quelques secondes.

Un test s'écrit comme une phrase : dans telle situation, telle condition doit être vraie.

```hcl
run "base_sans_port_ouvert" {
  command = plan
  assert {
    condition     = length(docker_container.base.ports) == 0
    error_message = "La base ne doit publier aucun port."
  }
}
```

## Le chemin d'un changement

```mermaid
flowchart LR
  A[Changement proposé dans git] --> B[Contrôle automatique]
  B --> C[Plan enregistré]
  C --> D{Garde-fou : destruction de données ?}
  D -->|oui| X[Refus]
  D -->|non| E[Une personne relit le plan]
  E --> F[Appliquer ce plan-là]
  F --> G[Plan de nuit : écart ?]
```

`service/appliquer.sh` enchaîne déjà plan, garde-fou et application. Sur GitHub, la première étape tiendrait dans un fichier `.github/workflows/controle.yml`, **non exécuté ici** :

```yaml
name: controle
on: pull_request
permissions:
  contents: read
jobs:
  controle:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - run: service/installer.sh
      - run: service/controle.sh
```

L'application automatique vient en dernier, et demande deux précautions : une clé d'accès réservée à cet usage, et l'accord d'une personne avant la production. Un plan lancé sur la proposition d'un inconnu exécute **son** code avec les clés du projet : ne jamais donner de secret à cette étape.

---
*Version décrite : OpenTofu 1.13.13, essais du 24 décembre 2026. Détails et preuves : [rapport d'essais](../annexes/A6-rapport-d-essais.md).*
