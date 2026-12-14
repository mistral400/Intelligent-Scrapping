# Bibliothèque ECHO

ECHO est une bibliothèque locale de présentation pour le CLI. Elle fournit les mêmes catégories de messages en Bash et en Python et évite les dépendances externes. La version Bash annonce `v0.1.1`; la version Python annonce `v0.1.0`. Cette documentation décrit ces fichiers, pas l’ancienne expérimentation Rust.

## Fichiers et fonctions

`echo/echo.sh` s’intègre avec `source echo/echo.sh`. Ses fonctions publiques sont `echo_info`, `echo_success`, `echo_warning`, `echo_error` et `echo_detail`. Elles acceptent un texte, un niveau d’indentation facultatif (0 par défaut) et un indicateur `last` (0 ou 1) pour dessiner la branche finale.

Les alias à tirets sont `ECHO-INFO`, `ECHO-SUCCESS`, `ECHO-WARN`, `ECHO-ERROR`, `ECHO-DETAIL`, `ECHO-STREAM`, `ECHO-COLOR`, `ECHO-LOAD` et `ECHO-SPIN`. `ECHO-COLOR` prend une couleur hexadécimale sur six chiffres, avec ou sans `#`, puis un texte. `ECHO-LOAD` prend une valeur courante, un total positif et un libellé. Ces deux fonctions retournent `2` si les arguments sont invalides. `ECHO-SPIN` prend un libellé, puis une commande et ses arguments; il retourne le code de retour de la commande, ou `2` s’il n’y a pas de commande.

Exemple Bash :

```bash
source echo/echo.sh
echo_info "Préparation"
echo_success "Terminé" 1 1
ECHO-SPIN "Lister le dépôt" -- ls .
```

`echo/echo.py` s’importe comme module `echo` après avoir ajouté le dossier `echo/` au chemin Python. L’API publique est `message(kind, text, level=0, last=False, stream=None)`, les raccourcis `info`, `success`, `warning`, `error`, `detail`, `stream(text, delay=0.02, output=None)` et la classe `Spinner(text, output=None, colors=None)`. `Spinner.start()` retourne l’objet; `finish(ok=True, text=None)` arrête l’animation et affiche la durée. `finish` lève `RuntimeError` si le spinner n’a pas démarré.

Exemple Python :

```python
import sys
sys.path.insert(0, "echo")
import echo

echo.info("Préparation")
echo.success("Terminé", level=1, last=True)
with_message = echo.Spinner("Lecture du registre").start()
with_message.finish(ok=True)
```

## Affichage et couleurs

Les catégories affichent un symbole : information `●`, succès `✓`, avertissement `!`, erreur `✗`, détail `·`. Les couleurs sont des séquences ANSI truecolor RGB. `ECHO_COLOR=1` force la couleur et `ECHO_COLOR=0` la désactive; la valeur par défaut `auto` l’active lorsque la sortie est un terminal et que `TERM` n’est pas `dumb`. Les fonctions Bash écrivent sur stdout. Les fonctions Python prennent un flux facultatif, stdout par défaut.

Les niveaux positifs forment une indentation arborescente avec `├─` ou `└─`. `echo_stream` / `ECHO-STREAM` et `echo.stream` écrivent progressivement sur un TTY; hors TTY, le texte est écrit d’un bloc. Le délai par défaut est de 0,02 seconde par caractère.

## Spinners et processus

Le spinner Bash est animé seulement si `ECHO_SPINNER_FD` (fd 1 par défaut) est un TTY et `TERM` n’est pas `dumb`. `ECHO-SPIN` ne démarre l’animation que si `ECHO_QUIET_TASK=1`; sinon, il affiche un message simple, exécute la commande et affiche son résultat avec la durée en secondes entières. Le spinner Bash tourne dans un sous-processus en arrière-plan, que `echo_spinner_finish` arrête avec `kill` et `wait`.

Le spinner Python utilise un thread daemon arrêté par un `threading.Event`, puis joint avec `join`. Un verrou réentrant protège les écritures simultanées de ce module. La classe Python mesure une durée monotone affichée à deux décimales. La couleur du spinner alterne entre bleu et rouge; le libellé et les messages utilisent les catégories de la palette.

Les deux versions vérifient le TTY avant d’écrire les séquences de spinner. Une redirection de sortie désactive donc l’animation automatiquement. Dans `pipeline.sh`, stdout et stderr sont copiés dans le journal; les couleurs ANSI sont retirées de la copie fichier et conservées sur le terminal si disponible.

## Compatibilité et limites

La bibliothèque Bash est écrite pour Bash 3.2 ou plus récent, sans tableaux associatifs ni fonctions Bash récentes comme `mapfile`. Elle utilise toutefois des symboles Unicode et les séquences truecolor ANSI, dont le rendu dépend du terminal. Les durées Bash sont arrondies à la seconde. La version Python nécessite une version moderne de Python 3 compatible avec le reste du projet.

Le spinner Bash tue le processus d’animation suivi; `sleep` peut avoir un très bref délai de terminaison. ECHO n’est pas un moteur de journalisation structuré et ne gère pas de niveaux configurables. `ECHO_COLOR=1` peut forcer des codes ANSI même dans un fichier; le pipeline retire ces codes de son journal.
