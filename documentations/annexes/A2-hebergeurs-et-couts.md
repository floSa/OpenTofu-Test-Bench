# A2. Hébergeurs et coûts

> **Objet** : donner les prix relevés, leur origine et les calculs.
> **Prérequis** : chapitre 05.
> **Version décrite** : prix publics hors taxes du 24 décembre 2026.
> **Statut des informations** : **[Vérifié]** observé ici ; **[Source]** lu sur la page officielle ; **[Estimation]** calcul non mesuré ; **[À tester]** non vérifié.
> **Précautions** : aucun achat n'a été fait. Les prix ont augmenté plusieurs fois en 2026 : les relire avant de commander.

## Sommaire

- [1. Prix relevés](#1-prix-relevés)
- [2. Calculs](#2-calculs)
- [3. Ce qui surprend sur une facture](#3-ce-qui-surprend-sur-une-facture)
- [4. Non relevé](#4-non-relevé)
- [Dépannage](#dépannage)
- [Sources](#sources)

## 1. Prix relevés

| Hébergeur | Machine | Processeurs, mémoire, disque | Heure | Mois | Statut |
|---|---|---|---|---|---|
| Hetzner | `cx23` | 2, 4 Go, 40 Go | 0,0096 € | 5,99 € | [Source] IPv4 et 20 To de trafic compris |
| Hetzner | `cpx12` (Helsinki) | 1, 2 Go, 40 Go | 0,0160 € | 9,99 € | [Source] |
| Hetzner | `cpx22` (Helsinki) | 2, 4 Go, 80 Go | 0,0272 € | 16,99 € | [Source] |
| OVHcloud | `d2-2` | 1, 2 Go, 25 Go | 0,0104 € | 5,71 € | [Source] IPv4 non comprise |
| OVHcloud | `d2-4` | 2, 4 Go, 50 Go | 0,0206 € | 11,44 € | [Source] IPv4 non comprise |

Autres postes [Source] : chez Hetzner, sauvegarde à partir de 1,098 € par mois selon la machine, copie instantanée (« snapshot ») 0,0143 € par Go et par mois ; chez OVHcloud, disque « Classic » environ 0,04307 € par Go et par mois.

Le 24 décembre 2026, les pages `cx` et `cpx` de Hetzner portaient la mention « This product is currently unavailable. Please check back later. » [Source] Le stock réel ne se voit qu'avec un compte [À tester].

## 2. Calculs

| Cas | Calcul | Résultat hors taxes | Statut |
|---|---|---|---|
| Essai de 3 heures, `cx23` | 3 × 0,0096 | 0,03 € | [Estimation] |
| Essai de 3 heures, `d2-4` | 3 × 0,0206 | 0,06 € | [Estimation] |
| Machine `cx23` oubliée un an | 12 × 5,99 | 71,88 € | [Estimation] |
| Disque de 10 Go oublié un an, OVHcloud | 12 × 10 × 0,04307 | 5,17 € | [Estimation] |

Ajouter la TVA. Le disque de Hetzner n'est pas compté, faute de prix à la source.

## 3. Ce qui surprend sur une facture

- Une machine **éteinte** est facturée comme une machine allumée, jusqu'à sa suppression [Source, Hetzner].
- Une adresse IPv4 réservée se paie même sans machine [Source, Hetzner et OVHcloud].
- Le disque protégé par `destroy = false` survit à `tofu destroy`, et continue d'être facturé [Vérifié sur l'imitation pour la survie].
- Une ressource disparue de l'état n'apparaît plus dans aucun plan, mais reste sur la facture. Contrôler la console une fois par mois.

## 4. Non relevé

- Prix du disque chez Hetzner : absent des pages lues.
- Prix de l'IPv4 chez OVHcloud : la page renvoie à l'espace client.
- Scaleway : ses pages de prix ont refusé la lecture automatique.

## Dépannage

Si un prix a changé, corriger ce tableau, puis celui du [chapitre 05](../manuel/05-deployer-ailleurs.md#ce-que-cela-coûte).

## Sources

Pages lues le 24 décembre 2026 :

- <https://www.hetzner.com/cloud/cost-optimized> et <https://www.hetzner.com/cloud/regular-performance>
- <https://docs.hetzner.com/cloud/billing/faq/>
- <https://www.ovhcloud.com/fr/public-cloud/prices/>
