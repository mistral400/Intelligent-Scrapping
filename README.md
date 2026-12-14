# Intelligent-Scrapping

Projet réalisé dans le cadre du cours 243-315-LI, Introduction aux systèmes d’exploitation, au Cégep Limoilou. Le programme extrait des renseignements sur les composants indiqués dans `liens.txt`, produit un classeur Excel et télécharge les fiches techniques PDF. Le Raspberry Pi exécute le scraping; le Mac reçoit l’export.

Le projet met en pratique Bash, Python, les processus, les fichiers, les journaux, les signaux, la découverte UDP et le transfert SSH/SCP. La version remise est l’implémentation Bash/Python. Aucune version expérimentale Rust d’ECHO n’est incluse.

## Architecture

```mermaid
flowchart LR
    Mac[MacBook Pro\nmacOS, rôle receiver]
    Pi[Raspberry Pi 5\nRaspberry Pi OS, rôle scraping]
    Inputs[liens.txt]
    Scraper[main.py]
    Results[Composanto.xlsx et PDF/]
    Export[export horodaté\n+ métadonnées et SHA-256]
    RegistryM[Registre PIPI local]
    RegistryP[Registre PIPI local]
    Mac <-->|Annonces UDP PIPI/1| Pi
    Pi --> Inputs --> Scraper --> Results --> Export
    Export -->|SSH/SCP| Mac
    Pi -->|Vérification SHA-256 par SSH| Mac
    Mac --- RegistryM
    Pi --- RegistryP
```

PIPI sert uniquement à découvrir les nœuds et leurs adresses. Chaque machine écrit son propre registre `pipi`. Le transfert de fichiers reste distinct et utilise SSH/SCP avec vérification stricte de la clé d’hôte. Consultez [PIPI](docs/scripts/PIPI.md) pour le format et les délais.

Le pipeline comporte huit étapes :

1. Vérifier les outils et bibliothèques requis.
2. Vérifier que le registre PIPI est actif, prêt et récent.
3. Lancer le programme d’extraction `main.py`.
4. Comparer les références de `liens.txt`, les lignes Excel et les PDF, puis vérifier leur format.
5. Copier les fichiers dans un export et recueillir leurs métadonnées.
6. Créer et vérifier `SHA256SUMS.txt`.
7. Transférer l’export vers le Mac par SSH/SCP.
8. Vérifier les sommes sur le Mac par SSH.

## Arborescence

```text
.
├── mac.bash, pi.bash       # Lanceurs des deux machines
├── pipeline.sh             # Pipeline en huit étapes
├── script.sh               # Découverte et registre PIPI
├── main.py                 # Programme d’extraction Python
├── liens.txt               # Liste des composants à traiter
├── echo/                   # Bibliothèque d’affichage Bash et Python
├── script/                 # Vérification, scraping, transfert, métadonnées
├── tests/local/             # Scénarios isolés et benchmark HTML
├── docs/scripts/            # Documentation technique des scripts
├── Backup/                  # Copie historique du programme Python
├── PDF/                     # Fiches PDF présentes dans le dépôt
└── Composant.xlsx           # Classeur présent dans le dépôt
```

`Fictif_PID.py`, `script_tr.sh` et `script/lancer-ancien.sh` sont des exemples historiques. Ils ne font pas partie du pipeline courant. `Backup/main.py`, `Digikey.html`, les PDF et `Composant.xlsx` sont conservés comme références ou données du projet; le classeur `Composant.xlsx` n’est pas lu par les scripts actuels. Les sorties d’exécution telles que `Composanto.xlsx`, `PDF/` et `resultats/` sont ignorées par Git.

## Prérequis

Sur les deux machines : Bash, Python 3.8 ou plus récent, OpenSSH (`ssh` et `scp`) et une connexion réseau locale permettant les annonces UDP diffusées sur le réseau choisi.

Sur le Raspberry Pi, `pipeline.sh` requiert aussi `ping`, `stat`, `shasum` ou `sha256sum`, et les bibliothèques Python `requests`, `beautifulsoup4`, `html5lib` et `openpyxl`. Le scraper utilise `html5lib` pour analyser les pages source et le benchmark HTML l’utilise également. Le code ECHO n’a pas de dépendance Python externe. La bibliothèque standard est utilisée pour le reste (`sys`, `pathlib`, `urllib.parse`, `json`, `threading`, `time`, etc.).

## Installation Python

Depuis la racine du dépôt sur le Raspberry Pi :

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
```

Sur macOS, Python 3 peut être installé depuis python.org ou Homebrew. Activez ensuite SSH dans Réglages système > Général > Partage > Connexion à distance. La clé d’hôte du Mac doit être connue du Raspberry Pi avant le transfert non interactif.

Les versions de `requirements.txt` sont celles déjà utilisées dans la configuration locale du projet; elles ne sont pas une mise à jour automatique vers les dernières versions.

## Configuration réseau

Les valeurs par défaut reflètent la configuration utilisée par le projet : adresse du Pi `192.168.77.2`, utilisateur SSH du Pi `matisserv`, diffusion PIPI `192.168.77.255`, port UDP `45875` et port SSH `22`. Adaptez-les au réseau existant; le projet ne modifie pas les interfaces ou routes de l’hôte.

Sur le Mac, les variables suivantes sont lues par `mac.bash` :

```bash
export PI_IP=192.168.77.2
export PI_USER=matisserv
export PI_SSH_PORT=22
export PI_PROJECT_DIR='~/Intelligent-Scrapping'
export PIPI_BROADCAST=192.168.77.255
export MAC_RESULTS_DIR="$HOME/Intelligent-Scrapping/resultats"
```

Sur chaque machine, `PIPI_PORT` règle le port d’annonce et d’écoute (par défaut `45875`), `PIPI_LISTEN_PORT` peut remplacer seulement le port d’écoute, `PIPI_BROADCAST` choisit l’adresse de diffusion, `PIPI_CLUSTER` choisit le nom du groupe et `PIPI_DIR` déplace les fichiers d’identité/registre. Le port et le groupe doivent correspondre des deux côtés.

Sur le Pi, les variables `SCRAPPING_MAC_USER`, `SCRAPPING_SSH_PORT` et `SCRAPPING_DEST` configurent le compte cible, le port SSH et le répertoire de réception du Mac. Les variables doivent être disponibles dans le shell qui exécute `pi.bash`; `SCRAPPING_DEST` doit être un chemin distant simple sans espaces ni caractères spéciaux.

Le modèle [`config.example.env`](config.example.env) répertorie les valeurs par défaut. Il n’est pas chargé automatiquement. Copiez-le vers `config.local.env`, adaptez-le, puis exportez les variables du fichier dans le terminal approprié :

```bash
cp config.example.env config.local.env
# Modifiez config.local.env, puis :
set -a
source config.local.env
set +a
```

Sourcez le fichier sur chaque machine où ses variables doivent être disponibles. Ne mettez jamais de mot de passe, clé privée ou jeton dans ce fichier.

## Exécution distribuée

Placez le dépôt dans `~/Intelligent-Scrapping` sur les deux machines, ou définissez `PI_PROJECT_DIR` sur le Mac. Vérifiez que la clé d’hôte SSH du Mac a été approuvée sur le Pi. Depuis le Mac, lancez :

```bash
cd ~/Code/Intelligent-Scrapping
bash mac.bash
```

Le lanceur vérifie le Pi, démarre le rôle `receiver` en arrière-plan, ouvre la session SSH vers le Pi et arrête son processus PIPI avec `trap`, `kill` et `wait` à la sortie. Sur le Pi, `pi.bash` démarre le rôle `scraping`, attend jusqu’à 30 secondes un registre PIPI prêt et récent, puis exécute `pipeline.sh`. Il peut aussi être lancé manuellement depuis le Pi avec `bash pi.bash`.

Pour démarrer uniquement la découverte à la main, exécutez sur chaque machine `bash script.sh receiver` ou `bash script.sh scraping`. Arrêtez le processus avec Ctrl-C. Détails : [lanceur Mac](docs/scripts/mac.bash.md), [lanceur Pi](docs/scripts/pi.bash.md), [pipeline](docs/scripts/pipeline.sh.md).

## Résultats

Chaque exécution crée un identifiant horodaté et un journal `logs/<identifiant>.log` sur le Pi. Le dossier `resultats/<identifiant>/` conserve les anciens résultats déplacés, l’export préparé et les métadonnées. Le Mac reçoit le dossier horodaté, contenant `Composanto.xlsx`, les PDF, `informations.txt` et `SHA256SUMS.txt`. Les sorties brutes temporaires `Composanto.xlsx` et `PDF/` sont remplacées/archivées à l’étape d’extraction.

## Tests locaux

Depuis la racine :

```bash
bash tests/local/run.sh all
bash tests/local/run.sh benchmark
```

`all` exécute la réussite puis les scénarios d’erreur attendus. `benchmark` répète cinq fois le pipeline local. Le banc utilise de vraies annonces UDP sur la boucle locale, mais remplace le transfert par une copie locale. Ces tests ne valident ni SSH/SCP entre les deux machines ni le Raspberry Pi. Les commandes et limites sont décrites dans [tests-locaux](docs/scripts/tests-locaux.md).

## Validation de la présentation et état de cette branche

Lors de notre présentation à l’enseignante, nous avons validé physiquement sur le Raspberry Pi 5 sous Raspberry Pi OS ARM64 la communication Ethernet avec le MacBook Pro, la découverte PIPI par UDP, le lancement distant par SSH, le transfert SCP, le pipeline complet et la vérification SHA-256 des fichiers reçus. La démonstration a fonctionné.

Après les changements de configuration de la branche, le scénario `all` a été exécuté deux fois sur macOS Apple Silicon. Il valide les annonces UDP sur la boucle locale et simule le transfert par copie. Cette mise à jour documentaire n’ajoute aucun changement fonctionnel. La branche préparée n’a pas été retestée physiquement sur le Pi ni par un transfert SCP réel. Le détail des deux niveaux de validation figure dans [tests-locaux](docs/scripts/tests-locaux.md).

## Limites connues

- Un essai local de transfert par copie ne prouve pas l’accès SSH/SCP ni l’intégrité d’un transfert réel entre machines.
- L’exécution complète dépend du réseau, de l’accès au site source, de SSH activé sur le Mac et de clés d’hôte approuvées.
- `script_tr.sh` utilise des options `ps` qui peuvent varier entre Linux et macOS; il est historique et n’est pas requis pour le pipeline.
- La découverte PIPI est destinée à un réseau local de confiance; ses annonces UDP ne sont pas authentifiées.
- Les requêtes des pages produit et de la page de fiche PDF n’ont pas de délai d’attente explicite; le téléchargement du fichier PDF, lui, utilise un délai de 30 secondes.
- Les essais physiques doivent être répétés sur le Pi après toute modification du pipeline ou de la configuration réseau.

## Contributions

Matisse Rhéaume-Viale a principalement réalisé les scripts Bash, l’orchestration Linux/macOS, les communications entre machines, PIPI, ECHO et le pipeline de traitement/validation. Faïçal Olaladé Agnila Akibou a principalement réalisé le programme Python d’extraction, l’extraction des données, le téléchargement des fiches techniques et la génération du classeur. Nous avons utilisé Git et GitHub pour collaborer et conserver l’historique. Les attributions incertaines des fichiers historiques ne sont pas déduites de leur seul contenu.

## Licence

Le dépôt est distribué sous licence MIT; consultez [LICENSE](LICENSE) pour le texte complet.

## Documentation détaillée

- [ECHO](docs/scripts/ECHO.md)
- [PIPI](docs/scripts/PIPI.md)
- [Lanceur Mac](docs/scripts/mac.bash.md)
- [Lanceur Raspberry Pi](docs/scripts/pi.bash.md)
- [Tests locaux](docs/scripts/tests-locaux.md)
- [Rapport final (PDF)](docs/rapport/rapport.pdf)
- [Source LaTeX du rapport](docs/rapport/rapport.tex)
- [Index des scripts](docs/scripts/)
