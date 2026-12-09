# Intelligent-Scrapping

## Présentation

Intelligent-Scrapping est notre projet final du cours d’introduction aux systèmes d’exploitation au Cégep Limoilou. Le programme récupère des informations sur des composants électroniques de LCSC et télécharge leurs fiches techniques. Le Raspberry Pi s’occupe du scraping et le Mac reçoit les fichiers.

Je suis principalement responsable de la partie Bash, Linux et des communications entre les machines. `main.py` est la partie développée par mon collègue.

## Les machines

| Machine | Rôle dans PIPI | Utilisation |
|---|---|---|
| Raspberry Pi 5 avec Raspberry Pi OS | `scraping` | Exécute le pipeline et prépare les résultats |
| MacBook Pro avec macOS | `receiver` | Se fait découvrir sur le réseau et reçoit les résultats |

Le rôle `receiver` identifie le nœud récepteur utilisé par PIPI. Les anciennes identités locales `ia` sont migrées automatiquement. Le pipeline actuel ne réalise pas d’analyse par intelligence artificielle.

## Comment le projet fonctionne

```mermaid
flowchart TD
    Pi[Paspberry Pi : pipeline.sh] --> V[script/verifier.sh]
    Pi --> L[script/lancer.sh]
    L --> M[main.py : scraping]
    M --> X[Classeur Excel et fiches PDF]
    Pi --> C[Validation et collecte des métadonnées]
    C --> H[Sommes SHA-256]
    Pi --> T[script/transfert.sh]
    T --> Mac[Mac : réception SSH/SCP]
    Mac --> R[Vérification des sommes]
    P1[script.sh sur le Pi] <-->|Annonces UDP PIPI| P2[script.sh sur le Mac]
```

`script.sh` diffuse régulièrement une annonce UDP qui contient l’identité et le rôle du nœud. Chaque ordinateur conserve son propre registre JSON. Quand les rôles `receiver` et `scraping` sont présents une fois chacun, PIPI indique que le réseau est prêt. PIPI affiche les changements d’état avec ECHO. Les annonces servent à la découverte; les fichiers sont envoyés séparément par SSH/SCP.

`pipeline.sh` vérifie les dépendances et le registre, lance le scraping et valide les résultats. Il collecte ensuite les métadonnées, génère les sommes SHA-256, transfère le dossier et vérifie les sommes sur la machine réceptrice. Chaque étape s’appuie sur un code de retour : une erreur arrête le pipeline.

## Installation et lancement

Sur Raspberry Pi OS, installer Python 3, les modules utilisés par `main.py`, le client SSH/SCP et les outils SHA-256. Sur le Mac, activer la réception SSH et approuver la clé d’hôte. Le pipeline utilise `StrictHostKeyChecking=yes` pour vérifier cette clé.

Démarrer PIPI sur le Mac :

```bash
cd ~/Code/Intelligent-Scrapping
bash script.sh receiver
```

Démarrer PIPI sur le Raspberry Pi :

```bash
cd ~/Intelligent-Scrapping
bash script.sh scraping
```

Dans un autre terminal du Pi, lancer le pipeline :

```bash
bash pipeline.sh
```

Les répertoires `logs/` et `resultats/`, le registre PIPI et les fichiers produits sont générés pendant l’exécution.

## ECHO

ECHO est une petite bibliothèque locale de présentation pour les scripts Bash et Python. Elle affiche des messages d’information, de détail, de réussite, d’avertissement et d’erreur. Elle anime les attentes seulement lorsque la sortie est un terminal. Les démonstrations se trouvent dans `echo/demo.sh` et `echo/demo.py`. `echo/demo_pipeline.sh` montre les huit étapes avec des résultats fictifs et ne lance pas de véritable scraping ni de transfert.

## Tests et résultats

Les essais physiques entre le Pi 5 et le Mac faits cet après-midi ne sont pas les mêmes que les essais locaux faits le soir après les changements. Les tests locaux utilisent deux répertoires temporaires indépendants et vérifient réellement les annonces UDP sur la boucle locale. Le transfert y est remplacé par une copie locale clairement indiquée; cela ne valide pas SSH/SCP.

Les cinq scénarios locaux (réussite, corruption, transfert échoué, nœud indisponible et dépendance manquante) ont été exécutés. Cinq exécutions locales du pipeline avec la version originale de `main.py` ont duré 4, 5, 4, 5 et 5 secondes, pour une moyenne de 4,6 secondes. Les scripts modifiés doivent encore être retestés sur le Raspberry Pi 5.

Pour les détails des scripts et des tests, voir [`docs/scripts/`](docs/scripts/).
