# 11. En cas de problème

> Ce chapitre part du message affiché et donne la cause, puis le geste.
> **Point de départ** : un message d'erreur, ou un plan surprenant.
> **Durée** : selon le cas. **Avant** : chapitre 03.

<!-- sans-capture : outil en ligne de commande -->

## Le message commence par « Error acquiring the state lock »

Ce titre recouvre quatre causes. **Lire la suite du message** avant tout.

| Suite du message | Cause | Geste |
|---|---|---|
| `resource temporarily unavailable`, `Workspace is already locked` | quelqu'un travaille | attendre, ou `-lock-timeout=60s` |
| `decryption failed` | mauvaise phrase de passe, ou état abîmé | vérifier la phrase, puis reprendre une copie |
| `could not be parsed as JSON` | état modifié à la main ou écriture coupée | reprendre une copie |

Avec un stockage S3, un verrou peut survivre à un ordinateur éteint brutalement. S'assurer que personne ne travaille, puis `tofu -chdir=<dossier> force-unlock <ID>`. PostgreSQL libère le sien tout seul.

## Autres messages

| Message | Cause | Geste |
|---|---|---|
| `already in use`, `already exists`, `uniqueness_error` | l'objet existe, mais pas dans l'état : état perdu, ou renommage | ne pas supprimer l'objet ; retrouver l'état, sinon `import` ([chapitre 06](06-erreurs-qui-coutent-cher.md)) |
| `Saved plan is stale` | l'état a changé depuis ce plan | refaire un plan, le relire |
| `Resource instance cannot be destroyed` | protection `prevent_destroy` | se demander pourquoi le plan veut détruire, avant de lever la protection |
| `timeout while waiting for state to become 'removed' (last state: 'in_use'...)` | le volume est encore utilisé par un conteneur | c'est souvent une chance : relire le plan |
| `Destroy was successful but left behind forgotten instances` | une ressource porte `destroy = false` | normal ; elle existe encore et peut être facturée |
| `Variables may not be used here` | ce réglage n'accepte qu'une valeur écrite en toutes lettres | écrire la valeur |
| `passphrase is too short` | moins de 16 caractères | en choisir une plus longue |
| `Cannot connect to the Docker daemon` | Docker est arrêté, ou droits manquants | lancer Docker ; vérifier le groupe `docker` |

## Le plan annonce des changements que personne n'a demandés

| Observation | Cause probable |
|---|---|
| toujours les mêmes, juste après avoir appliqué | une valeur choisie par le système, absente des fichiers : l'écrire ([chapitre 04](04-modifier-detruire-recreer.md#une-surprise-fréquente--le-plan-qui-ne-se-calme-jamais)) |
| une valeur revient en arrière | changement fait à la main, ou variable donnée par `-var` la fois précédente |
| tout est à créer | mauvais dossier, ou état absent : **ne pas appliquer** |

## Une ressource est abîmée et il faut la refaire

`tofu -chdir=<dossier> plan -replace=docker_container.api` annonce sa destruction et sa recréation ; `service/appliquer.sh <dossier> -replace=docker_container.api` les exécute. Ne jamais le faire sur un disque de données.

## Le service ne répond pas alors qu'OpenTofu a réussi

OpenTofu a créé les objets ; il ne sait pas s'ils fonctionnent. En local : `docker logs banc-tofu-api`, puis `docker logs banc-tofu-base`. Sur une machine louée : `/var/log/cloud-init-output.log`.

---
*Version décrite : OpenTofu 1.13.13, essais du 24 décembre 2026. Détails et preuves : [rapport d'essais](../annexes/A6-rapport-d-essais.md).*
