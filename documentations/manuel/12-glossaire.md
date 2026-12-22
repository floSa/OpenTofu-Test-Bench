# 12. Glossaire

> Les mots du manuel, en une phrase chacun.
> **Point de départ** : un mot inconnu. **Durée** : une minute.

| Mot | Sens |
|---|---|
| Appliquer (`apply`) | faire ce que le plan annonce |
| Backend | l'endroit où l'état est rangé : fichier, PostgreSQL, stockage S3 |
| cloud-init | l'outil qui règle une machine louée à son premier démarrage |
| Dérive | écart entre les fichiers et la réalité, dû à un changement fait à la main |
| État (`state`) | le fichier où OpenTofu note ce qu'il a créé ; il contient des secrets |
| Fournisseur (`provider`) | le greffon qui parle à un système : Docker, Hetzner |
| Garde-fou | ici, le programme `relire_plan.py`, qui refuse un plan dangereux |
| HCL | le langage des fichiers `.tf` |
| Import | confier à OpenTofu un objet qui existe déjà |
| Module | un dossier de ressources réutilisable, avec des paramètres |
| Plan | la liste de ce qui va changer, affichée avant d'agir |
| Ressource | une chose gérée : machine, disque, conteneur, mot de passe |
| Sortie (`output`) | une valeur affichée à la fin, par exemple une adresse |
| Tunnel SSH | liaison chiffrée qui fait apparaître un service distant sur son ordinateur |
| Variable | un réglage que l'on donne de l'extérieur |
| Verrou (`lock`) | ce qui empêche deux personnes d'écrire l'état en même temps |

---
*Version décrite : OpenTofu 1.13.13, essais du 24 décembre 2026.*
