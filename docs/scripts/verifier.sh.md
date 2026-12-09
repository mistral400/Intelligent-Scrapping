# `script/verifier.sh` — vérification des dépendances

Le pipeline commence par ce script pour vérifier que les outils nécessaires sont installés. `command -v` recherche les commandes dans le `PATH`. Les tests `python3 -c "import ..."` vérifient que les modules peuvent être chargés par Python.

Quand une dépendance manque, `ERREUR` passe à `1`. Le script continue les autres vérifications afin de montrer tous les problèmes dans une seule exécution, puis retourne cette valeur au pipeline.

```bash
command -v shasum > /dev/null 2>&1 || command -v sha256sum > /dev/null 2>&1
```

Les deux noms sont vérifiés parce que macOS et Linux n’installent pas toujours la même commande pour calculer SHA-256. On voit ici la recherche de programmes, les tests de dépendances et la propagation d’un code de retour entre scripts.
