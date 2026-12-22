# Carte de l'interface

OpenTofu n'a pas d'écran : la carte liste ses commandes, relevées par `tofu -help` en version 1.13.13, et le chapitre qui les couvre.

| Commande | Rôle | Manuel qui le couvre |
|---|---|---|
| `init` | prépare un dossier, télécharge les fournisseurs | 03 |
| `validate` | contrôle l'écriture | 05, 09 |
| `plan` | annonce les changements | 03, 04 ; `-destroy` 04, `-detailed-exitcode` 06, `-out` 06 |
| `apply` | applique | 03 ; `-lock-timeout` 08 |
| `destroy` | détruit tout | 04, 06 |
| `test` | lance les tests | 05, 09 |
| `fmt` | met en forme | 09 |
| `state` | lit ou modifie l'état | 03 (`list`), 07 (`show`) ; `mv` et `rm` non couverts : les blocs `moved` et `removed` se relisent dans git |
| `import` | reprend un objet existant | 06, par un bloc `import` |
| `show` | affiche l'état ou un plan | 07 |
| `output` | affiche les sorties | 07, cité |
| `force-unlock` | libère un verrou resté fermé | 11, non essayé |
| `version` | version | 02 |
| `workspace` | plusieurs états dans un dossier | 09, expliqué et écarté |
| `console` | essaie une expression | Non couvert : utilisé seulement par l'essai 05 |
| `graph`, `providers`, `metadata`, `get` | informations et téléchargements | Non couvert : usage occasionnel |
| `login`, `logout` | registre ou service distant | Non couvert : demande un compte |
| `refresh`, `taint`, `untaint` | anciennes façons de faire | Non couvert : `plan -refresh-only` (06) et `-replace` (11) les remplacent |
