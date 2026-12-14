# `pi.bash` — lanceur du Raspberry Pi

`pi.bash` démarre le rôle PIPI `scraping`, attend que le Mac `receiver` soit visible, puis lance `pipeline.sh`. Le script se déplace à la racine du dépôt depuis son propre chemin.

## Prérequis et configuration

Le Pi doit disposer de Bash, Python 3, `ping`, `ssh`, `scp`, `stat`, `shasum` ou `sha256sum`, des dépendances de `requirements.txt` et d’une connexion au Mac. Les variables `PIPI_BROADCAST`, `PIPI_PORT`, `PIPI_LISTEN_PORT`, `PIPI_CLUSTER` et `PIPI_DIR` sont lues par le service PIPI selon les valeurs configurées dans `script.sh`. `PIPI_BROADCAST` vaut `192.168.77.255` par défaut dans ce lanceur.

Pour SSH/SCP vers le Mac, `SCRAPPING_MAC_USER` choisit le compte (par défaut `matisserheaume-viale`), `SCRAPPING_SSH_PORT` le port (par défaut `22`) et `SCRAPPING_DEST` le dossier distant (par défaut `~/Intelligent-Scrapping/resultats/`). Il faut que ces variables soient présentes dans l’environnement du processus Pi. Le code exige un chemin destination sans espaces ni caractères autres que lettres, chiffres, `_`, `.`, `/`, `~` et `-`.

## Ordre d’exécution et processus

1. Déterminer la racine du dépôt, charger ECHO et créer `logs/`.
2. Démarrer `bash script.sh scraping --broadcast ...` en arrière-plan et conserver son PID. Sa sortie va dans `logs/pipi-pi.log`.
3. Définir `wait_network`, qui vérifie jusqu’à 30 fois (une seconde d’intervalle) que le service tourne et que `pipi` indique `ready`, `discovery_running` et une mise à jour âgée de 0 à 10 secondes.
4. Afficher l’attente avec `ECHO-SPIN`, puis lancer `bash pipeline.sh` avec `ECHO_QUIET_TASK=1`.
5. À la sortie ou à l’interruption, le trap envoie `kill` au processus de découverte et `wait` sa fin.

Un registre absent, invalide, périmé ou pas prêt entraîne l’échec de l’attente. Si `script.sh` meurt avant la fin, `wait_network` retourne immédiatement une erreur. Le pipeline propage ses codes d’erreur; `set -euo pipefail` arrête le lanceur sur une étape échouée. INT et TERM retournent respectivement 130 et 143.

## Dépannage

- Lisez `logs/pipi-pi.log` pour les erreurs de socket, de port, de diffusion ou de verrou déjà pris.
- Comparez l’adresse de diffusion, le port et le groupe PIPI du Pi et du Mac.
- Vérifiez `pipi`: les rôles doivent apparaître exactement une fois chacun et le registre doit être récent.
- Exécutez `bash script/verifier.sh` pour voir les outils et modules manquants.
- Si SSH/SCP échoue après la découverte, vérifiez que le Mac autorise la connexion distante, que l’utilisateur et le port sont exacts et que la clé d’hôte du Mac est approuvée sur le Pi. La vérification stricte d’hôte est activée; ne la désactivez pas pour contourner une erreur.
- Un échec d’intégrité doit être investigué à partir du journal du pipeline et des sommes `SHA256SUMS.txt` de l’export concerné.

Lors de la présentation, la version alors présentée a exécuté le pipeline distribué avec succès sur le Raspberry Pi. Les ajustements de cette branche après la présentation ont été vérifiés localement, sans nouvel essai physique sur le Pi.
