# Rapport de mission : OpenTofu

> Bilan de fin de mission. Chaque ligne renvoie à un fichier du dépôt.

## Livré

Un manuel de douze chapitres, trois annexes, une fiche technique, une infrastructure locale, un module, deux environnements, une infrastructure chez Hetzner écrite et testée sans compte, onze essais rejouables. Entrée : [sommaire](README.md).

## Résultats en cinq lignes

1. Une API, sa base, son réseau et son disque se créent en 12 secondes et se recréent à l'identique ; les données, non.
2. Renommer la base et son disque dans les fichiers vide la base (six fois sur six), et tout finit au vert ; `prevent_destroy` ne l'empêche pas, `destroy = false` et le garde-fou, oui.
3. L'état contient les mots de passe en clair ; le chiffrement intégré règle ce point et refuse aussi les retouches.
4. Deux états séparés pour une même infrastructure ne provoquent aucune erreur, jusqu'à ce que l'un détruise ce que l'autre utilise.
5. Face à une imitation de l'hébergeur, le vrai fournisseur crée, remplace et détruit tout, sauf le disque des données, comme voulu.

## Vérifié ou non

| Élément | Statut | Preuve ou raison |
|---|---|---|
| Installation et parcours 03, 07, 09 depuis une copie neuve du dépôt | fait, sans obstacle | premier service prêt en 17 s, binaire compris, images déjà présentes ; sortie non conservée |
| Erreurs provoquées, chiffrement, travail à deux | fait | [essais 02 à 04, 10 et 11](annexes/A1-evaluation.md#2-ce-que-chaque-essai-prouve) |
| Machine chez un hébergeur réel | **non fait** | pas de compte ; [liste complète](annexes/A6-rapport-d-essais.md#3-non-testé) |
| Relecture novice | deux passes par un regard neuf, corrigées | journal |
| Contrôle des faits | une passe, corrigée | journal |
| Rien ne reste sur la machine | fait | [`09`](../banc-essai/resultats/opentofu/09-controle.txt) |

## Limites

- L'imitation de l'hébergeur a été écrite pour ce banc : elle ne dit rien du stock, des droits ni du démarrage réel.
- Les prix sont ceux d'un jour, et celui du disque Hetzner manque.
- Ansible, Kubernetes et Pulumi sont comparés sur documentation.

## Décisions en attente

| N° | Décision | Option prudente retenue |
|---|---|---|
| 1 | Dépôt GitHub | aucun ; commits locaux seulement |
| 2 | Essai réel chez un hébergeur, avec un plafond de dépense | rien n'est créé ; marche à suivre au [chapitre 05](manuel/05-deployer-ailleurs.md#avec-un-compte--la-marche-à-suivre) |
