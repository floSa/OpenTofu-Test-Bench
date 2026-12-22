# Banc d'essai

Chaque script affiche ses commandes et leurs sorties. Le lancer depuis la racine du dépôt, après `service/installer.sh`, un seul à la fois, quand `infra/local` est détruit. Tous nettoient derrière eux, sauf le premier.

| Script | Ce qu'il montre | Durée |
|---|---|---|
| `opentofu/01_cycle_de_vie.sh` | créer, modifier, détruire, recréer | 1 min ; laisse `infra/local` en marche |
| `opentofu/02_erreurs.sh` | état perdu, retouché, dérive, renommage, verrou, secret | 2 à 3 min |
| `opentofu/03_chiffrement.sh` | chiffrer l'état, se tromper de phrase | 20 s |
| `opentofu/04_a_deux.sh` | deux états, puis un état partagé et son verrou | 1 min |
| `opentofu/05_hebergeur.sh` | vérifications sans compte, premier démarrage rejoué | 1 à 2 min, télécharge Ubuntu |
| `opentofu/06_environnements.sh` | module, essai et production | 1 min |
| `opentofu/07_oublier_sans_detruire.sh` | `destroy = false` face à un renommage | 10 s |
| `opentofu/08_hebergeur_imite.sh` | cycle complet chez un hébergeur imité | 1 à 2 min |
| `opentofu/09_controle.sh` | contrôle automatique, ses refus, restes sur la machine | 10 s |
| `opentofu/10_etat_s3.sh` | état dans un stockage S3 : verrou, anciennes versions | 1 à 2 min |
| `opentofu/11_renommer_plusieurs_fois.sh` | le renommage répété six fois | 4 min |

Exemple, en gardant la sortie :

```bash
bash banc-essai/opentofu/03_chiffrement.sh | tee donnees/03.txt
```

Les sorties de référence sont dans `resultats/opentofu/`.
