# 04. Modifier, détruire, recréer

> Ce chapitre apprend à lire un plan : c'est le geste le plus important du manuel.
> **Point de départ** : le service du chapitre 03 est en marche.
> **Durée** : 15 minutes. **Avant** : chapitre 03.
> **Risque** : `tofu destroy` efface aussi les données. Ce n'est pas le cas de `docker compose down`.

<!-- sans-capture : outil en ligne de commande -->

## Relancer sans rien changer

```bash
tofu -chdir=infra/local plan
```

*Résultat* : `No changes. Your infrastructure matches the configuration.` C'est le contrôle de base : les fichiers et la réalité disent la même chose.

## Lire un plan

| Signe | Sens | Attention |
|---|---|---|
| `+` | créer | |
| `~` | modifier sur place | en général sans coupure |
| `-/+` | **détruire puis recréer** | coupure, et perte de ce que la ressource contenait |
| `-` | détruire | |
| `# forces replacement` | le réglage responsable du `-/+` | à chercher en premier |

## Modifier

**Étape 1. Changer le modèle : l'API est remplacée**

```bash
tofu -chdir=infra/local plan -var modele=faux-modele-2
```

```text
  # docker_container.api must be replaced
      ~ env          = (sensitive value) # forces replacement
Plan: 1 to add, 0 to change, 1 to destroy.
```

Docker ne sait pas changer une variable d'un conteneur existant : il faut en faire un autre. La base et son volume ne figurent pas dans le plan, donc rien ne leur arrive.

```bash
service/appliquer.sh infra/local -var modele=faux-modele-2
```

```bash
curl http://127.0.0.1:18200/sante
```

*Résultat* : `"modele":"faux-modele-2","questions":1`. Nouveau modèle, question conservée. L'API est restée absente environ quatre secondes.

**Étape 2. Changer la mémoire : simple retouche**
Dans `infra/local/main.tf`, bloc `docker_container` `api`, écrire `memory = 384`. Demander le plan avec la même variable que ci-dessus :

```text
  # docker_container.api will be updated in-place
      ~ memory       = 512 -> 384
Plan: 0 to add, 1 to change, 0 to destroy.
```

Même ressource, deux réglages, deux conséquences très différentes. Seul le plan le dit. Remettre ensuite 512.

La valeur donnée par `-var` n'est pas retenue : sans elle, le plan suivant propose de revenir à `faux-modele-1`. Un choix durable s'écrit dans un fichier.

## Détruire

**Étape 1. Voir d'abord**

```bash
tofu -chdir=infra/local plan -destroy
```

*Résultat* : `Plan: 0 to add, 0 to change, 7 to destroy.` Dans la liste : `docker_volume.donnees`. Les questions enregistrées vont disparaître.

**Étape 2. Détruire**

```bash
service/appliquer.sh infra/local --detruire
```

*Résultat* : `Apply complete! Resources: 0 added, 0 changed, 7 destroyed.` Quelques secondes suffisent. L'image de PostgreSQL reste sur la machine, comme demandé.

## Recréer à l'identique

```bash
service/appliquer.sh infra/local
```

*Résultat* : sept ressources, la même adresse, le même service, en une douzaine de secondes. Mais `"questions":0`, et un nouveau mot de passe : **OpenTofu recrée la structure, jamais le contenu**. Les données demandent une sauvegarde à part.

## Une surprise fréquente : le plan qui ne se calme jamais

La première version de cet exemple proposait deux modifications à chaque plan, même juste après avoir appliqué :

```text
      - memory_swap  = 1024 -> null
```

Le fichier fixait `memory`, mais pas `memory_swap`. Docker avait choisi lui-même la seconde valeur, et le fournisseur voulait la retirer. Le remède est d'écrire la valeur : `memory_swap = 512`. Ne pas laisser traîner un tel écart : quand chaque plan annonce des changements sans importance, on cesse de les lire, et le jour où l'un d'eux compte, il passe.

---
*Version décrite : OpenTofu 1.13.13, fournisseur Docker 4.7.0, essais du 24 décembre 2026. Détails et preuves : [rapport d'essais](../annexes/A6-rapport-d-essais.md).*
