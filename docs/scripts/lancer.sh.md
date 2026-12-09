# `script/lancer.sh` — lancement du programme

Ce script retrouve la racine du projet, vérifie que `main.py` existe, puis le lance avec Python 3. Il mesure aussi le temps pris et transmet au pipeline le code de retour de Python.

`SCRIPT_DIR` représente le dossier du lanceur et `PROJET_DIR` remonte à la racine. Le script ne dépend donc pas du dossier courant du terminal.

```bash
python3 main.py
RC=$?
```

Je garde le code immédiatement après la commande, car chaque nouvelle commande change `$?`. À la fin, `exit $RC` retourne ce résultat au processus parent. `main.py` appartient à mon collègue; ce script sert à l’exécuter sans modifier sa logique.
