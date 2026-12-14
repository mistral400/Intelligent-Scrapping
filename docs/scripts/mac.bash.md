# `mac.bash` — lanceur du Mac

`mac.bash` prépare le nœud `receiver` sur macOS et ouvre le lancement distant de `pi.bash` sur le Raspberry Pi. Le script est lancé depuis n’importe quel répertoire; il retrouve la racine du dépôt depuis son propre chemin.

## Prérequis et configuration

Le Mac doit disposer de Bash, Python 3, `ping`, `ssh`, `open` et d’une connexion réseau vers le Pi. Le compte SSH du Pi doit être accessible. Les valeurs par défaut sont `PI_IP=192.168.77.2`, `PI_USER=matisserv`, `PI_SSH_PORT=22`, `PIPI_BROADCAST=192.168.77.255`, `PI_PROJECT_DIR=~/Intelligent-Scrapping` et `MAC_RESULTS_DIR=$HOME/Intelligent-Scrapping/resultats`.

Ces paramètres sont surchargés par variables d’environnement. `PIPI_PORT`, `PIPI_LISTEN_PORT`, `PIPI_CLUSTER` et `PIPI_DIR`, s’ils sont exportés dans le processus local, sont lus par `script.sh` lancé sur le Mac. Le lancement SSH ne transmet pas ces variables ni les chemins locaux du Mac. Sur le Pi, `pi.bash` charge son propre `config.local.env`; les paramètres PIPI communs doivent y avoir les mêmes valeurs. Le répertoire distant configuré par `PI_PROJECT_DIR` est interprété relativement au dossier personnel du compte Pi et ne devrait pas contenir d’espaces ni de segments `.` ou `..`.

## Ordre d’exécution

1. Trouver et sélectionner la racine du dépôt, puis charger ECHO.
2. Démarrer un trap de nettoyage pour le processus PIPI.
3. Créer `logs/` et le dossier local de résultats.
4. Vérifier le Pi avec `ping -c 1` et valider que la diffusion est une adresse IPv4.
5. Démarrer `bash script.sh receiver --broadcast ...` en arrière-plan; stdout et stderr vont dans `logs/pipi-mac.log`.
6. Enregistrer son PID et vérifier après une seconde qu’il tourne toujours.
7. Ouvrir SSH interactif vers le compte Pi et exécuter `pi.bash` dans le dépôt distant.
8. À la fin ou à l’interruption, `cleanup` envoie `kill` au service PIPI et attend sa sortie avec `wait`.
9. Si le SSH se termine normalement, afficher le chemin des résultats et l’ouvrir avec `open`.

Le code de retour du SSH remonte par `set -e`; le message final et l’ouverture du dossier ne sont donc atteints que si le lancement distant s’est terminé sans erreur. Un échec de `ping`, de validation de diffusion, de lancement PIPI ou de SSH arrête le script. Les signaux INT et TERM sont convertis en codes 130 et 143, puis le trap EXIT effectue le nettoyage.

## Dépannage

- Si le Pi ne répond pas, vérifiez son adresse, sa connexion et le pare-feu; `ping` est un contrôle préalable qui peut aussi être bloqué par le réseau.
- Si PIPI s’arrête, lisez `logs/pipi-mac.log` et vérifiez le rôle, le port et le registre local.
- Si SSH échoue, vérifiez l’utilisateur, le port, le répertoire du dépôt et les clés d’accès du Pi.
- Si le résultat n’apparaît pas sur le Mac, vérifiez le compte et le chemin de destination configurés dans l’environnement du Pi; le Mac ouvre par défaut `MAC_RESULTS_DIR`.
- Les annonces PIPI ne valident pas le service SSH du Mac. Vérifiez séparément l’accès à distance et l’acceptation de la clé d’hôte par le Pi.

Lors de la présentation, la version alors présentée a fonctionné lors de l’essai physique Mac–Raspberry Pi. Le présent lanceur a depuis été modifié pour rendre la configuration plus explicite; il n’a pas été retesté avec le Pi physique.
