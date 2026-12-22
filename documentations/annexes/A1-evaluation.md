# A1. Évaluation : mesures et résultats

> **Objet** : dire ce que valent les affirmations du manuel, durée et preuves à l'appui.
> **Prérequis** : avoir lu les chapitres 01 à 04.
> **Version décrite** : OpenTofu 1.13.13, fournisseurs Docker 4.7.0, Random 3.9.1, Hetzner 1.72.0 ; essais du 24 décembre 2026.
> **Statut des informations** : **[Vérifié]** observé ici, renvoi au résultat brut ; **[Source]** lu dans la documentation officielle ; **[Estimation]** calcul non mesuré ; **[À tester]** non vérifié.
> **Précautions** : une seule machine (12 fils de calcul, 32 Go), partagée avec d'autres programmes, images déjà téléchargées.

## Sommaire

- [1. Durées](#1-durées)
- [2. Ce que chaque essai prouve](#2-ce-que-chaque-essai-prouve)
- [3. Cas négatifs](#3-cas-négatifs)
- [4. Auto-critique](#4-auto-critique)
- [Dépannage](#dépannage)
- [Sources](#sources)

## 1. Durées

| Mesure | Valeur | Statut |
|---|---|---|
| Créer les 7 ressources, service prêt | 12,2 s | [Vérifié] [`01`](../../banc-essai/resultats/opentofu/01-cycle-de-vie.txt) |
| Relancer sans changement (plan, garde-fou, application) | 2,7 s | [Vérifié] même fichier |
| Remplacer l'API | environ 4 s d'absence | [Vérifié] même fichier, 1 s de destruction et 3 s de création |
| Détruire puis recréer | environ 22 s | [Estimation] 10 s entre deux heures affichées, plus la durée d'une création |
| `service/controle.sh` | 3,5 s | [Vérifié] [`09`](../../banc-essai/resultats/opentofu/09-controle.txt) |

## 2. Ce que chaque essai prouve

| Essai | Conclusion | Résultat brut |
|---|---|---|
| Cycle de vie | la structure revient à l'identique, les données non | [`01`](../../banc-essai/resultats/opentofu/01-cycle-de-vie.txt) |
| Écart permanent | `memory` sans `memory_swap` donne un plan qui ne se calme jamais | [`01b`](../../banc-essai/resultats/opentofu/01b-ecart-permanent-memory-swap.txt) |
| Erreurs | état perdu, retouché, dérive, renommage, verrou, plan périmé, secret | [`02`](../../banc-essai/resultats/opentofu/02-erreurs.txt) |
| Renommage répété | six pertes sur six ; avec le réglage `name`, deux sur deux. Un passage de l'essai 02 montre l'inverse : l'ordre des opérations n'est pas garanti | [`11`](../../banc-essai/resultats/opentofu/11-renommer.txt), [`02`](../../banc-essai/resultats/opentofu/02-erreurs.txt) |
| Chiffrement | un `plan` ne chiffre pas l'état existant, un `apply` oui | [`03`](../../banc-essai/resultats/opentofu/03-chiffrement.txt) |
| À deux | deux états séparés : aucun message d'erreur, perte pour l'un | [`04`](../../banc-essai/resultats/opentofu/04-a-deux.txt) |
| État dans un stockage S3 | verrou tenu cinq fois sur cinq, verrou oublié libéré, état effacé retrouvé | [`10`](../../banc-essai/resultats/opentofu/10-etat-s3.txt) |
| Hébergeur, sans compte | plan correct, premier démarrage accepté et rejoué | [`05`](../../banc-essai/resultats/opentofu/05-hebergeur.txt) |
| Environnements | détruire l'essai ne touche pas la production | [`06`](../../banc-essai/resultats/opentofu/06-environnements.txt) |
| `destroy = false` | protège d'un renommage, là où `prevent_destroy` échoue | [`07`](../../banc-essai/resultats/opentofu/07-oublier-sans-detruire.txt) |
| Contrôle automatique | tests simulés, garde-fou, limite de `validate`, rien ne reste sur la machine | [`09`](../../banc-essai/resultats/opentofu/09-controle.txt) |
| Hébergeur imité | cycle complet du vrai fournisseur, disque conservé | [`08`](../../banc-essai/resultats/opentofu/08-hebergeur-imite.txt) |

## 3. Cas négatifs

| Essai | Attendu | Obtenu |
|---|---|---|
| SSH ouvert à tout Internet, centre hors Europe, machine trop grosse | refus | refus, avant tout appel [Vérifié] |
| Module avec un nom hors `banc-tofu-` | refus | refus [Vérifié] |
| Plan qui détruit un volume | refus du garde-fou | refus [Vérifié] |
| Mauvaise phrase de passe, phrase trop courte, état chiffré retouché | refus | refus [Vérifié] |
| Suppression du disque avec `delete_protection` seul | la documentation du fournisseur annonce que le verrou est levé tout seul | non levé pour le disque : refus après plusieurs tentatives [Vérifié] sur l'imitation, confirmé par la lecture du code 1.72.0 |

## 4. Auto-critique

- L'imitation de l'hébergeur a été écrite pour ce banc. Elle prouve ce que **demande** le fournisseur, pas ce que Hetzner **répondra**.
- Le service est petit : sept ressources. Rien n'est dit de la lenteur d'un plan sur des centaines.
- Un seul système : Linux sous WSL2, processeur AMD.
- Kubernetes, Ansible et Pulumi sont comparés sur documentation, sans essai.

## Dépannage

Un essai interrompu laisse des ressources `banc-tofu-*`. Les voir : `docker ps -a --filter name=banc-tofu-`, puis relancer l'essai, qui commence par refaire sa copie de travail. S'il échoue sur un nom déjà pris, supprimer à la main les objets `banc-tofu-*` restants, et eux seuls.

## Sources

- Résultats bruts : `banc-essai/resultats/opentofu/`.
- Protection contre la suppression : <https://github.com/hetznercloud/terraform-provider-hcloud/blob/v1.72.0/docs/index.md>
