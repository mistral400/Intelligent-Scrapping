# `script.sh` — découverte PIPI

Ce script fait connaître chaque ordinateur à l’autre. Je l’ai séparé du pipeline parce que la découverte doit rester active pendant que le Raspberry Pi travaille.

Le début du fichier trouve le dossier où se trouve le script, puis lance le code Python intégré. Le rôle choisi est `receiver` ou `scraping` (les anciennes identités `ia` sont migrées). `PIPI_DIR` permet de placer l’identité et le registre dans un dossier particulier, absolu ou relatif à la racine du dépôt. C’est pratique pour garder les données des deux nœuds séparées. Le lanceur Pi, le pipeline et le script de transfert utilisent tous ce même chemin.

```python
sock.sendto(json.dumps(payload, separators=(",", ":")).encode("utf-8"), DEST)
```

Cette ligne prépare une annonce JSON compacte et l’envoie en UDP. UDP convient ici parce que l’annonce est courte et répétée régulièrement. Il n’est pas utilisé pour envoyer les fichiers. Ceux-ci passent ensuite par SSH/SCP.

Le fichier `.pipi.lock` empêche de démarrer deux services dans le même dossier. Le registre est écrit dans un fichier temporaire puis remplacé de façon atomique. SIGINT et SIGTERM permettent d’arrêter proprement la boucle et d’inscrire que le service est arrêté. Cela met en pratique les processus de longue durée, les sockets, les signaux, les verrous et les fichiers.

ECHO affiche les changements de présence et les rôles manquants ou en double, sans répéter chaque annonce UDP.
