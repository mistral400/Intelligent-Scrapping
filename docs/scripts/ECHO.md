# ECHO

ECHO est une bibliothèque de présentation pour les scripts du projet. Elle fournit des messages d’information, de réussite, d’avertissement, d’erreur et de détail. Les fichiers `echo.sh` et `echo.py` gardent les versions Bash et Python séparées et sans dépendances externes.

Les fonctions Bash sont `echo_info`, `echo_success`, `echo_warning`, `echo_error` et `echo_detail`. En Python, elles sont accessibles sous `echo.info(...)`, `echo.success(...)` et les autres noms correspondants. Les couleurs et les animations ne sont affichées que lorsque la sortie est un terminal. Les démos permettent de voir le résultat sans lancer de véritable opération réseau.

Le pipeline conserve les couleurs dans le terminal via `ECHO_COLOR` et retire les séquences de couleur du journal. Les animations restent désactivées lorsque la sortie est redirigée.
