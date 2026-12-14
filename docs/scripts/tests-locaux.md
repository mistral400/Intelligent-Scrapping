# Tests locaux

`tests/local/run.sh` construit un banc dans un répertoire temporaire, copie les scripts et le programme d’extraction, crée un environnement virtuel et installe `tests/local/requirements.txt`. Le Raspberry Pi et le Mac physiques ne sont pas utilisés. Le test ouvre deux services UDP sur la boucle locale, avec des ports d’écoute différents, puis vérifie que les deux rôles se découvrent.

La validation du pipeline appelle cependant `main.py`, qui effectue son extraction réelle depuis le réseau et le site source. Il faut donc un accès Internet compatible avec ce programme. Les dossiers de test sont isolés et supprimés à la fin; `--keep` conserve le dossier pour diagnostic. Le script ne modifie pas le registre PIPI du dépôt.

## Scénarios du lanceur

Toutes les commandes se lancent depuis la racine du dépôt :

```bash
bash tests/local/run.sh normal
bash tests/local/run.sh corruption
bash tests/local/run.sh transfert-echec
bash tests/local/run.sh noeud-indisponible
bash tests/local/run.sh dependance-manquante
bash tests/local/run.sh pipi-dir
bash tests/local/run.sh benchmark
bash tests/local/run.sh all
```

On peut ajouter `--keep` en second argument pour conserver les journaux temporaires, par exemple `bash tests/local/run.sh all --keep`.

| Mode | Objectif et conditions initiales | Critère de réussite attendu | Limite |
|---|---|---|---|
| `normal` | Démarre deux services PIPI isolés puis lance une exécution complète. Nécessite les bibliothèques installables et l’accès réseau au site source. | Scraping, validations, copie locale et sommes distantes simulées terminent sans erreur. | Le transfert est une copie locale; ce n’est ni SSH/SCP ni le Pi réel. La source web est réelle. |
| `corruption` | Exécute le pipeline, puis remplace le script de transfert dans le bac à sable par un wrapper qui altère le classeur après copie. | La vérification SHA-256 détecte la corruption et le pipeline ne s’annonce pas terminé avec succès. | L’altération est injectée dans le dossier temporaire, pas dans les données du dépôt. |
| `transfert-echec` | Dirige la copie de test vers `/dev/null/impossible`. | Le pipeline retourne une erreur de copie et n’atteint pas l’étape 8. | Teste l’échec du `cp` local, pas une panne SCP. |
| `noeud-indisponible` | Arrête le service receiver isolé, attend l’expiration PIPI, puis relance le contrôle. | Le pipeline rejette le réseau sans le deuxième rôle. | L’arrêt est simulé entre deux processus locaux. |
| `dependance-manquante` | Place un faux `python3` qui retourne immédiatement une erreur avant les outils réels. | Le contrôle des dépendances détecte une dépendance manquante. | Ne désinstalle ni ne change Python sur l’hôte. |
| `pipi-dir` | Place les deux registres hors des racines de projet, vérifie `pi.bash`, puis exécute le pipeline et le transfert local. | Le lanceur, le pipeline et `script/transfert.sh` trouvent le registre dans le chemin personnalisé. | Le transfert demeure une copie locale; ce scénario ne valide pas SSH/SCP physique. |
| `benchmark` | Répète cinq fois le pipeline complet dans le bac à sable. | Les cinq exécutions doivent réussir; les durées sont affichées par le pipeline. | Inclut le réseau/source et la copie locale; ne mesure pas isolément une optimisation ni SSH/SCP. |
| `all` | Enchaîne la découverte avec répertoires PIPI personnalisés, le lanceur Pi, la réussite normale puis corruption, transfert impossible, rôle absent et dépendance manquante. | Le chemin PIPI personnalisé est utilisé de bout en bout et chaque erreur attendue est reconnue. | N’inclut pas `benchmark`; le pipeline normal utilise encore la source web. |

Le script exige Python avec OpenSSL 1.1.1 ou plus récent pour installer les dépendances via pip. `SCRAPPING_TEST_PYTHON` peut sélectionner explicitement un interpréteur. Sans cette variable, le script cherche aussi `/opt/homebrew/bin/python3` sur macOS. Il n’installe rien dans l’environnement Python du projet ou du système : le venv est dans le dossier temporaire.

## Benchmark HTML indépendant

`tests/local/benchmark_html.py` compare l’extraction des éléments HTML par thread et directement, à partir d’un fichier local fourni en argument :

```bash
python3 -m pip install -r tests/local/requirements.txt
python3 tests/local/benchmark_html.py Digikey.html
```

Il parse le document avec BeautifulSoup et `html5lib`, huit fois par répétition et cinq répétitions par méthode; il affiche minimum, médiane, moyenne et maximum. C’est un microbenchmark local du parcours HTML, pas un benchmark du scraping complet. Les mesures dépendent de la machine et ne démontrent pas à elles seules une amélioration du projet.

## Niveau de preuve

- **Processus isolés locaux :** registres séparés, injection d’erreurs dans des copies temporaires et validation réelle des scripts Bash/Python utilisés par le banc.
- **UDP local réel :** les annonces circulent entre deux sockets liées à la boucle locale; cela ne vérifie pas la diffusion sur le réseau physique.
- **Transfert local simulé :** `SCRAPPING_LOCAL_TRANSFER=1` remplace SSH/SCP par `cp` et vérifie ensuite les sommes dans le dossier cible. Ce résultat ne valide pas SSH, SCP, les clés d’hôte, le Mac ou le Raspberry Pi.
- **Version de la présentation :** lors de la présentation devant l’enseignante, la communication Ethernet MacBook–Raspberry Pi 5 sous Raspberry Pi OS ARM64, la découverte UDP, l’exécution SSH, le transfert SCP, le pipeline distribué et la vérification d’intégrité ont été validés physiquement. La démonstration a réussi.
- **Branche préparée après la présentation :** après les changements de configuration, et avant la présente mise à jour documentaire, le mode `all` a été relancé localement deux fois sur macOS Apple Silicon. Il a réussi son parcours nominal et détecté la corruption, l’échec de copie, l’absence du nœud receiver et la dépendance manquante. Ces exécutions ont utilisé UDP sur la boucle locale et le transfert simulé par copie; elles ne retestent pas le Pi, le réseau Ethernet, SSH ni SCP.

Les essais physiques ci-dessus concernent la version présentée avant les changements de finalisation. Aucun nouvel essai physique de cette branche n’a été effectué. Les temps antérieurs cités dans d’anciens comptes rendus ne sont pas une mesure de la branche actuelle.
