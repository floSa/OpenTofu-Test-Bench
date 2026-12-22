# 05. Déployer un service IA ailleurs que chez soi

> Ce chapitre décrit une machine louée chez un hébergeur européen, qui lance l'API à son premier démarrage.
> **Point de départ** : le dossier du dépôt, l'alias `tofu` défini (chapitre 02). Aucun compte n'est nécessaire pour tout ce qui est marqué « sans compte ».
> **Durée** : 40 minutes. **Avant** : chapitres 03 et 04.
> **Risque** : la dernière partie, avec un compte, coûte de l'argent dès la création. Une machine éteinte reste facturée ; seule une machine détruite ne l'est plus.

<!-- sans-capture : outil en ligne de commande -->

## Ce qui a été exécuté, et ce qui ne l'a pas été

| Vérifié ici, sans compte | Non exécuté |
|---|---|
| les fichiers sont valides et leurs règles de sécurité testées | la création d'une vraie machine chez Hetzner |
| le vrai fournisseur Hetzner crée, remplace et détruit tout, face à une **imitation locale** de l'hébergeur | l'acceptation de la commande par l'hébergeur : stock, droits, prix |
| le fichier de premier démarrage est accepté par l'outil d'Ubuntu qui le lira | l'installation de Docker sur une vraie machine, le montage du vrai disque |
| les fichiers qu'il dépose lancent le service (sur la machine d'essai) | le redémarrage de la machine, le tunnel SSH et la facture |

## Les mêmes idées, d'autres ressources

| Chez soi (chapitre 03) | Chez l'hébergeur | Rôle |
|---|---|---|
| le Docker de la machine | `hcloud_server` | là où tourne le service |
| `docker_volume` | `hcloud_volume` | le disque des données |
| `ip = "127.0.0.1"` | `hcloud_firewall` | qui peut entrer |
| rien | `hcloud_ssh_key` | la clé pour se connecter |
| `docker_container` | `cloud-init` et Docker Compose | lancer l'API et la base |

`cloud-init` est l'outil présent sur les machines Ubuntu louées : au tout premier démarrage, il lit un fichier fourni par le client, installe les paquets demandés et lance une commande.

```mermaid
flowchart LR
  P[Ordinateur personnel] -->|tunnel SSH, port 22| F[Pare-feu : une seule adresse admise]
  subgraph Hébergeur
    F --> S[Machine Ubuntu : API et PostgreSQL par Docker Compose]
    S --- D[(Disque des données, séparé)]
  end
```

L'API n'est **pas** ouverte à Internet : elle n'a pas de mot de passe. On la joint par un tunnel SSH, une liaison chiffrée qui la fait apparaître sur son propre ordinateur.

## Quatre choix de conception

1. **Le disque est séparé de la machine.** Changer une ligne de l'API remplace la machine entière ; les données restent.
2. **Le mot de passe de la base naît sur la machine**, et non dans OpenTofu. Il n'apparaît donc ni dans l'état, ni dans le plan. Le meilleur secret dans l'état est celui qui n'y est pas.
3. **OpenTofu n'a pas le droit d'effacer le disque** : `destroy = false`. Il l'oublie, il ne le détruit pas. L'hébergeur refuse aussi de son côté (`delete_protection`).
4. **Les erreurs chères sont refusées dès le plan** : ouverture à tout Internet, centre de données hors de l'Union européenne, machine trop grosse.

Le quatrième point s'écrit dans `infra/hebergeur/variables.tf`. Après une adresse, `/32` veut dire « elle seule », et `/0` « tout Internet ».

```hcl
validation {
  condition     = can(cidrnetmask(var.adresse_admin)) && endswith(var.adresse_admin, "/32")
  error_message = "Écrire une seule adresse IPv4, suivie de /32. Toute ouverture plus large est refusée."
}
```

## Vérifier sans compte

**Étape 1. Contrôler les fichiers**

```bash
tofu -chdir=infra/hebergeur init
```

```bash
tofu -chdir=infra/hebergeur validate
```

*Résultat* : `Success! The configuration is valid.` Ne pas s'arrêter là : `validate` contrôle l'écriture, pas le sens. Pendant les essais, `validate` a accepté une ligne interdite, que seul le plan a refusée.

**Étape 2. Lancer les tests**

```bash
tofu -chdir=infra/hebergeur test
```

```text
  run "pare_feu_ferme"... pass
  run "donnees_protegees"... pass
  run "premier_demarrage"... pass
  run "refuse_tout_internet"... pass
  run "refuse_hors_europe"... pass
  run "refuse_grosse_machine"... pass
  run "refuse_la_moitie_d_internet"... pass

Success! 7 passed, 0 failed.
```

Un fournisseur **simulé** (`mock_provider`) répond à la place de Hetzner : aucun appel, aucune clé, une seconde. Un message « left behind forgotten instances » s'affiche aussi : c'est `destroy = false` qui s'applique au disque imaginaire du test.

**Étape 3. Dérouler tout le cycle face à une imitation**

```bash
bash banc-essai/opentofu/08_hebergeur_imite.sh
```

Un petit programme imite l'hébergeur sur `127.0.0.1`. Le vrai fournisseur Hetzner lui parle comme au vrai. Ce que l'essai montre :

| Geste | Résultat |
|---|---|
| Créer | `5 added` : clé, pare-feu, disque, machine, branchement du disque |
| Relancer | `No changes` |
| Changer une ligne de l'API | la machine et le branchement sont remplacés, **pas** le disque |
| Renommer le disque dans les fichiers | l'ancien est oublié, pas effacé ; la création du nouveau échoue car le nom est pris. La machine, elle, a déjà pu être détruite |
| Tout détruire | tout part, sauf le disque, encore là **et encore facturé** |

## Avec un compte : la marche à suivre

Cette partie n'a pas été exécutée.

1. Détruire le service local s'il tourne encore, car il occupe le même port : `service/appliquer.sh infra/local --detruire`.
2. Créer un projet chez Hetzner Cloud, puis une clé d'accès (« API token ») en lecture et écriture. Fixer une alerte de dépense dans la console.
3. Donner la clé par une variable d'environnement, jamais dans un fichier. Avec `read -rs`, elle n'entre pas dans l'historique du terminal. Coller la clé, puis Entrée : rien ne s'affiche, c'est normal.

   ```bash
   read -rs HCLOUD_TOKEN && export HCLOUD_TOKEN
   ```

4. Créer une clé SSH si besoin (`ssh-keygen -t ed25519`), puis renseigner les deux variables. `curl -4 https://ifconfig.me` donne son adresse publique : la mettre à la place de `203.0.113.7`, en gardant `/32`. Une fausse adresse interdirait l'accès à une machine déjà facturée.

   ```bash
   export TF_VAR_cle_ssh_publique="$(cat ~/.ssh/id_ed25519.pub)"
   ```

   ```bash
   export TF_VAR_adresse_admin="203.0.113.7/32"
   ```

5. Lire d'abord le [chapitre 07](07-secrets-et-chiffrement.md) et placer son fichier `chiffrement.tf` dans `infra/hebergeur/`. Puis lancer `service/appliquer.sh infra/hebergeur`, **lire le plan**, et taper `oui`. La facturation commence là.
6. Attendre quelques minutes. À la fin de l'étape précédente, une ligne `tunnel = "ssh -N -L ..."` s'est affichée : copier la commande entre guillemets et la lancer. Elle ne rend pas la main, c'est normal. Dans un second terminal : `curl http://127.0.0.1:18200/sante`. En cas de silence, se connecter par `ssh root@<adresse>` (l'adresse est donnée par `tofu -chdir=infra/hebergeur output adresse_ip`) et lire `/var/log/cloud-init-output.log`.
7. Détruire : `service/appliquer.sh infra/hebergeur --detruire`. La commande se termine par un message d'erreur annonçant un objet « forgotten » : c'est le disque. Le supprimer dans la console, protection retirée, quand les données ne servent plus.
8. Vérifier dans la console qu'il ne reste rien, puis révoquer la clé d'accès.

« Appliqué » ne veut pas dire « en service » : OpenTofu rend la main dès que la machine existe, avant que l'API réponde.

## Ce que cela coûte

Prix hors taxes relevés le 24 décembre 2026 sur les pages publiques des hébergeurs. TVA française : ajouter 20 %.

| Poste | Hetzner, Helsinki | OVHcloud |
|---|---|---|
| Machine, 2 processeurs et 4 Go | `cx23` : 0,0096 € par heure, 5,99 € par mois au plus, IPv4 comprise | `d2-4` : 0,0206 € par heure, 11,44 € par mois, IPv4 en plus |
| Disque de 10 Go | prix absent de la page consultée | environ 0,43 € par mois |
| Sauvegarde de la machine | à partir de 1,10 € par mois selon la machine | non relevé |

| Usage | Calcul | Total hors taxes |
|---|---|---|
| Un essai de 3 heures puis destruction | 3 × 0,0096 € | environ 3 centimes, plus le disque |
| Un mois complet | machine `cx23` | 5,99 €, plus le disque et la sauvegarde |

Deux réserves. Ce jour-là, la page de Hetzner affichait **toutes** ces machines comme « currently unavailable » : prévoir un second choix avant de s'engager. Et ces machines n'ont pas de carte graphique : elles conviennent à une API qui appelle un modèle hébergé ailleurs, pas à un modèle local. L'appel au modèle peut alors coûter bien plus que la machine.

## Changer d'hébergeur

Les idées restent, les ressources changent toutes : `hcloud_server` n'existe pas chez OVHcloud. OpenTofu évite d'apprendre un outil par hébergeur ; il ne rend pas l'infrastructure transportable. Ce qui se transporte ici, c'est le dossier de l'API, `compose.yaml` et `demarrer.sh`.

---
*Version décrite : OpenTofu 1.13.13, fournisseur Hetzner 1.72.0, essais du 24 décembre 2026. Détail des prix : [annexe A2](../annexes/A2-hebergeurs-et-couts.md). Preuves : [rapport d'essais](../annexes/A6-rapport-d-essais.md).*
