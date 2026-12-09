# `script_tr.sh` — surveillance d’un processus

Ce script cherche le processus `Fictif_PID.py` et affiche son PID, sa commande, son état, son utilisation CPU et mémoire et ses threads. Il s’agit d’un outil de surveillance séparé; le pipeline principal ne l’appelle pas.

`pgrep -f -n` sélectionne le processus correspondant le plus récent. Les appels `ps` lisent les renseignements exposés par le système. Le test `[ -n "$PID_processus" ]` distingue un processus actif d’un processus absent.

Ces commandes illustrent les PID, les états de processus et l’utilisation des ressources. Certaines options de `ps`, comme `-T`, diffèrent selon le système; ce script historique doit être vérifié avant de l’utiliser sur macOS.
