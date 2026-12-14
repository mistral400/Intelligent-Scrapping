# `script/transfert.sh` — transfert des résultats

Ce script reçoit le dossier préparé par `pipeline.sh`. Il lit le registre pour obtenir l’adresse du nœud `receiver`, vérifie le nombre d’arguments et confirme que le chemin correspond à un fichier ou un dossier.

Avant l’envoi, `ssh` vérifie la connexion et crée le dossier distant. Ensuite `scp` transfère les données. `-r` n’est utilisé que pour copier un dossier. Les options non interactives et le délai de connexion évitent d’attendre indéfiniment une réponse au clavier ou un serveur inaccessible.

Pour les tests, `SCRAPPING_LOCAL_TRANSFER=1` utilise `cp` vers `SCRAPPING_DEST`. Le script annonce alors que SSH/SCP ne sont pas testés. Le code de retour de la copie ou de SCP remonte au pipeline, qui peut arrêter les étapes suivantes.
