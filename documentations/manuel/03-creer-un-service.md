# 03. Créer un service complet

> Ce chapitre crée, par une commande, une API avec un faux modèle, sa base de données, un réseau et un disque.
> **Point de départ** : le dossier du dépôt, dans le terminal où `tofu` vient d'être défini.
> **Durée** : 15 minutes. **Avant** : chapitre 02.
> **Risque** : le fournisseur Docker agit sur le vrai Docker de la machine. Ici, tout ce qui est créé porte un nom en `banc-tofu-`, et un garde-fou refuse le reste.

<!-- sans-capture : outil en ligne de commande -->

## Ce qui va être créé

```mermaid
flowchart LR
  U[Navigateur ou curl] -->|127.0.0.1:18200| A[API avec un faux modèle]
  subgraph banc-tofu-reseau
    A --> B[(PostgreSQL)]
  end
  B --- V[Volume banc-tofu-donnees]
```

Le faux modèle répond toujours par une phrase toute faite. Il suffit pour apprendre, sans carte graphique ni clé.

## Lire les fichiers

Le dossier `infra/local/` contient quatre fichiers. OpenTofu lit tous les fichiers `.tf` d'un dossier comme un seul : le découpage est une habitude, pas une obligation.

| Fichier | Contenu |
|---|---|
| `versions.tf` | la version d'OpenTofu et des fournisseurs |
| `variables.tf` | ce que l'on peut changer sans toucher au reste : le modèle, le port |
| `main.tf` | les ressources |
| `outputs.tf` | ce qui s'affiche à la fin : l'adresse |

Une ressource s'écrit toujours de la même façon : un type, un nom choisi, des réglages.

```hcl
resource "docker_volume" "donnees" {
  name = "banc-tofu-donnees"
}
```

`docker_volume` est le **type**, fixé par le fournisseur. `donnees` est le nom **dans les fichiers**, à soi. `banc-tofu-donnees` est le nom **dans Docker**. Ne pas confondre les deux derniers : le [chapitre 06](06-erreurs-qui-coutent-cher.md#renommer-une-ressource) montre une base effacée par cette confusion.

Une ressource peut en citer une autre :

```hcl
volumes {
  volume_name    = docker_volume.donnees.name
  container_path = "/var/lib/postgresql/data"
}
```

De cette phrase, OpenTofu déduit l'ordre : le volume d'abord, le conteneur ensuite. Il n'y a pas d'ordre à écrire.

## Créer

**Étape 1. Préparer le dossier**

```bash
tofu -chdir=infra/local init
```

La commande télécharge les fournisseurs. `-chdir` indique le dossier où travailler.

*Résultat* : `OpenTofu has been successfully initialized!` Le fichier `.terraform.lock.hcl` note les versions exactes : il va dans git.

**Étape 2. Demander le plan**

```bash
tofu -chdir=infra/local plan
```

*Résultat* : une longue liste, où chaque ressource à créer est précédée d'un `+`. Rien n'est encore fait. La ligne qui compte est la dernière :

```text
Plan: 7 to add, 0 to change, 0 to destroy.
```

Le mot de passe de la base apparaît comme `(sensitive value)` : masqué à l'écran. Il reste pourtant lisible ailleurs ([chapitre 07](07-secrets-et-chiffrement.md)).

**Étape 3. Appliquer**

```bash
service/appliquer.sh infra/local
```

La commande habituelle d'OpenTofu est `tofu apply` : elle affiche le plan et demande de taper `yes`. Le script du dépôt ajoute un contrôle : il enregistre le plan, le fait relire par un petit programme, le « garde-fou », demande de taper `oui`, puis applique **ce plan-là**.

Le garde-fou refuse deux choses : une ressource Docker étrangère au manuel, et la destruction d'un disque de données. Pour détruire volontairement, l'accord se donne par l'option `--detruire` (chapitre 04).

*Résultat* :

```text
plan accepté
...
docker_container.api: Creation complete after 3s
Apply complete! Resources: 7 added, 0 changed, 0 destroyed.

Outputs:
adresse = "http://127.0.0.1:18200"
```

Compter une douzaine de secondes quand les images sont déjà là, davantage la première fois, selon la connexion.

**Étape 4. Vérifier**

```bash
curl -X POST 'http://127.0.0.1:18200/question?texte=Quel+est+le+delai+de+livraison'
```

```text
{"modele":"faux-modele-1","reponse":"Réponse simulée à « Quel est le delai de livraison » (6 mots)"}
```

```bash
curl http://127.0.0.1:18200/sante
```

*Résultat* : `"questions":1`. La question est dans la base.

**Étape 5. Voir ce qu'OpenTofu a retenu**

```bash
tofu -chdir=infra/local state list
```

```text
docker_container.api
docker_container.base
docker_image.api
docker_image.postgres
docker_network.prive
docker_volume.donnees
random_password.base
```

C'est le contenu de l'état, rangé dans `infra/local/terraform.tfstate`. Ce fichier ne va **jamais** dans git : il contient le mot de passe.

## Bon à savoir

- **Une image partagée ne doit pas disparaître avec le service.** Sans le réglage `keep_locally = true`, détruire le service demanderait aussi à Docker de supprimer l'image de PostgreSQL, dont d'autres projets peuvent se servir.
- **`wait = true`** fait attendre que la base réponde avant de lancer l'API. Sans lui, « créé » veut seulement dire « démarré ».

---
*Version décrite : OpenTofu 1.13.13, fournisseur Docker 4.7.0, essais du 24 décembre 2026. Détails et preuves : [rapport d'essais](../annexes/A6-rapport-d-essais.md).*
