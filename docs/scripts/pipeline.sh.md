# `pipeline.sh` — exécution complète

C’est le script principal pour lancer le travail sur le Raspberry Pi. Il appelle les autres scripts dans l’ordre et vérifie que les résultats sont utilisables avant de les transférer.

`set -euo pipefail` fait arrêter l’exécution si une commande échoue, si une variable attendue n’existe pas ou si un élément d’un pipeline shell retourne une erreur. `RUN_ID` donne un nom propre à chaque exécution. `tee` garde les messages visibles dans le terminal tout en les ajoutant au journal de `logs/`.

Les étapes sont : vérifier les dépendances, vérifier le registre PIPI, lancer `main.py`, contrôler Excel et les PDF, collecter les métadonnées, générer et vérifier SHA-256, transférer les fichiers puis vérifier à distance.

```bash
"${hash_cmd[@]}" -c SHA256SUMS.txt
```

Le script choisit `shasum` ou `sha256sum` selon l’outil installé. La même vérification faite après le transfert permet de repérer une modification du fichier. Le mode local des tests utilise une copie explicite à la place de SSH/SCP.

Ce script utilise des processus enfants, les codes de retour, les fichiers, les journaux, les empreintes et les communications entre ordinateurs.
