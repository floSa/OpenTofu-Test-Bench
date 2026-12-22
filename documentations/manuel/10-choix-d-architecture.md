# 10. Choix d'architecture : quel outil pour quel besoin

> Ce chapitre aide à choisir entre Docker Compose, OpenTofu, Ansible, Kubernetes et Pulumi, et à défendre ce choix.
> **Point de départ** : aucun ; ce chapitre peut se lire seul.
> **Durée** : 10 minutes. **Avant** : chapitre 01.

<!-- sans-capture : chapitre de décision -->

Seuls Docker Compose et OpenTofu ont été essayés pour ce manuel. Le reste vient des documentations officielles.

## Ce ne sont pas des concurrents directs

Chaque outil répond à une question différente.

| Question | Outil |
|---|---|
| Quelles machines, quels disques, quels réseaux existent ? | **OpenTofu**, Terraform ou **Pulumi** |
| Qu'y a-t-il d'installé et de réglé **dans** ces machines ? | **Ansible** (ou `cloud-init`, une seule fois, au démarrage) |
| Quels conteneurs tournent sur **une** machine ? | **Docker Compose** |
| Quels conteneurs tournent sur **plusieurs** machines, et qui remplace ceux qui tombent ? | **Kubernetes** |

## Lequel pour quel besoin

| Situation | Choix | Pourquoi | Ce qui ferait changer d'avis |
|---|---|---|---|
| Un service sur sa propre machine | Docker Compose seul | rien d'autre à créer | un deuxième lieu où l'installer |
| Un service chez un hébergeur, recréable | OpenTofu et Docker Compose | la machine, le pare-feu et le disque sont écrits et relus | plus de deux ou trois machines |
| Des machines qui existent déjà, chez un client, à régler et mettre à jour | Ansible | se connecte par SSH, sans rien installer sur elles ni tenir d'état | si on les jette et recrée au lieu de les réparer : OpenTofu et une image préparée |
| Un service qui doit survivre à la panne d'une machine, ou changer d'échelle seul | Kubernetes, **loué**, créé par OpenTofu | il surveille et répare en continu, ce qu'OpenTofu ne fait pas | personne pour s'en occuper : deux machines et un répartiteur suffisent souvent |
| Une équipe de développeurs, une infrastructure pleine de logique | Pulumi | s'écrit en Python ou TypeScript, avec les outils habituels du langage | équipe mélangée, ou client qui demande Terraform |
| Un client déjà équipé de Terraform | Terraform | mêmes idées, mêmes fichiers à peu de chose près ; ne pas imposer une migration | un besoin d'état chiffré ou une politique de logiciel libre |

## Comparer ce qui compte

| Point | Compose | OpenTofu | Ansible | Kubernetes | Pulumi |
|---|---|---|---|---|---|
| Langage | YAML | HCL (le langage des fichiers `.tf`) | YAML | YAML | Python, TypeScript, Go… |
| Montre le plan avant d'agir | en partie | oui, point fort | en partie (`--check`) | en partie (`diff`) | oui |
| Agit en continu | non, Docker relance | non | non | oui, point fort | non |
| État à protéger | non | **oui** | non | oui, dans le cluster | **oui** ; chez l'éditeur par défaut, ailleurs au choix |
| Licence | Apache 2.0 | MPL 2.0 | GPL 3.0 | Apache 2.0 | Apache 2.0 |
| Coût d'entrée | une heure | une journée | une journée | des semaines | une journée si l'on connaît le langage |

La dernière ligne est une appréciation, pas une mesure.

## La décision pour un premier service IA

**Contexte** : une API qui appelle un modèle, une base, quelques utilisateurs, une seule personne pour s'en occuper.

**Décision** : OpenTofu pour la machine, le disque et le pare-feu ; Docker Compose pour le service ; `cloud-init` pour relier les deux ; l'état chiffré et rangé hors de l'ordinateur.

**Écarté** :

- *Compose seul* : la machine resterait faite à la main, donc impossible à refaire avec certitude ;
- *Kubernetes* : il résout la panne d'une machine et le changement d'échelle. Aucun des deux problèmes n'existe encore, et il demande de l'entretien ;
- *Ansible* : la machine est remplacée, pas réparée. Il reviendrait si elle devait vivre des années ;
- *Pulumi* : écrire en Python est agréable, mais HCL limite volontairement ce que l'on peut faire, et se relit plus vite par quelqu'un d'autre.

**Le prix accepté** : changer l'API remplace la machine, donc une coupure de quelques minutes à chaque livraison. Au-delà d'une livraison par semaine, séparer les deux : OpenTofu pour la machine, un simple `docker compose up -d --build` sur la machine pour l'API.

**Revoir ce choix si** : le service doit rester ouvert pendant une panne ; une deuxième personne livre chaque jour ; le modèle doit tourner sur une carte graphique louée à l'heure ; le client impose un autre outil.

## Cinq questions à se faire poser

1. Où est l'état, qui peut le lire, et quand sa restauration a-t-elle été essayée ?
2. Que se passe-t-il si quelqu'un renomme la base dans les fichiers ?
3. Que reste-t-il à payer après `tofu destroy` ?
4. Si l'hébergeur double ses prix, que faut-il réécrire ?
5. Qui sait refaire tout cela en l'absence de l'auteur ?

---
*Version décrite : OpenTofu 1.13.13, essais du 24 décembre 2026. Sources : [rapport d'essais](../annexes/A6-rapport-d-essais.md#sources).*
