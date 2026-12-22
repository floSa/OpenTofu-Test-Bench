# 02. Installer OpenTofu

> Ce chapitre télécharge OpenTofu dans le dossier du dépôt et vérifie qu'il est authentique.
> **Point de départ** : un terminal Linux ou WSL2, avec Docker qui fonctionne (`docker version` affiche « Client » et « Server »). Les commandes `curl`, `gpg`, `python3` et `git` sont présentes sur Ubuntu.
> **Durée** : 2 minutes. **Avant** : chapitre 01.

<!-- sans-capture : outil en ligne de commande -->

## Pourquoi vérifier

OpenTofu reçoit les clés qui permettent de créer et de détruire des machines. Un binaire falsifié aurait les mêmes pouvoirs. Le script d'installation fait donc deux contrôles : la **signature** prouve que la liste des sommes vient bien du projet OpenTofu, puis la **somme de contrôle** prouve que l'archive est celle de cette liste.

## Installer

**Étape 1. Entrer dans le dossier du dépôt**
Le dépôt est le dossier qui contient ce manuel. S'il est ailleurs, écrire son chemin complet.

```bash
cd OpenTofu-Test-Bench
```

**Étape 2. Lancer l'installation**

```bash
service/installer.sh
```

*Résultat* :

```text
signature : valide (E3E6E43D84CB852EADB0051D0C0AF313E5FD9F80)
tofu_1.13.13_linux_amd64.tar.gz: OK
OpenTofu v1.13.13
on linux_amd64
```

Rien n'est installé sur le système. Le programme est dans `donnees/outils/`, les fournisseurs iront dans `donnees/greffons/`. Pour désinstaller : supprimer ces deux dossiers, après avoir détruit ce qui a été créé ([chapitre 04](04-modifier-detruire-recreer.md#détruire)).

**Étape 3. Raccourcir la commande**
Dans ce manuel, `tofu` désigne le programme du dépôt. Dans le terminal en cours, taper :

```bash
alias tofu="$PWD/service/tofu.sh"
```

```bash
tofu version
```

*Résultat* : `OpenTofu v1.13.13`. L'alias disparaît à la fermeture du terminal : à chaque nouvelle ouverture, revenir dans le dossier du dépôt et le retaper. Toutes les commandes du manuel se lancent depuis ce dossier.

## Bon à savoir

- Le script vise Linux sur processeur Intel ou AMD. Pour un autre système, la page officielle est <https://opentofu.org/docs/intro/install/>.
- Une version figée évite les surprises : deux personnes qui n'ont pas la même version peuvent obtenir deux plans différents.
- « permission denied » en parlant à Docker, dans les chapitres suivants : l'utilisateur n'est pas dans le groupe `docker`.

---
*Version décrite : OpenTofu 1.13.13, essais du 24 décembre 2026. Détails et preuves : [rapport d'essais](../annexes/A6-rapport-d-essais.md).*
