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

### Scraper Python

Le scraper lit les URL de `liens.txt`, envoie des requêtes avec `requests` et analyse les pages avec BeautifulSoup et `html5lib`. Des threads distincts extraient les caractéristiques et téléchargent les fiches; `threading.Lock()` protège la liste partagée et `join()` attend les threads. L’URL PDF réelle vient du JSON `__NEXT_DATA__` (`props.pageProps.previewPdfUrl`); le fichier est téléchargé par blocs de 8192 octets. `openpyxl` crée `Composanto.xlsx`, met le tableau en forme et ajuste la largeur des colonnes.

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
├── PDF/                     # Fiches générées à l'exécution
└── Composant.xlsx           # Classeur présent dans le dépôt
```

`Fictif_PID.py`, `script_tr.sh` et `script/lancer-ancien.sh` sont des exemples historiques. Ils ne font pas partie du pipeline courant. `Backup/main.py`, `Digikey.html` et `Composant.xlsx` sont conservés comme références ou données du projet; le classeur `Composant.xlsx` n’est pas lu par les scripts actuels. `PDF/`, `Composanto.xlsx` et `resultats/` sont des sorties générées et ignorées par Git. Les quatre anciennes fiches encore présentes localement ne sont pas requises par les scripts ni par les tests.

## Prérequis

Sur les deux machines : Bash, Python 3.9 ou plus récent, OpenSSH (`ssh` et `scp`) et une connexion réseau locale permettant les annonces UDP diffusées sur le réseau choisi. Python 3.9 est requis par la version épinglée de `requests`.

Sur le Raspberry Pi, `pipeline.sh` requiert aussi `ping`, `stat`, `shasum` ou `sha256sum`, et les bibliothèques Python `requests`, `beautifulsoup4`, `html5lib` et `openpyxl`. Le scraper utilise `html5lib` pour analyser les pages source et le benchmark HTML l’utilise également. Le code ECHO n’a pas de dépendance Python externe. La bibliothèque standard est utilisée pour le reste (`sys`, `pathlib`, `urllib.parse`, `json`, `threading`, `time`, etc.).

## Installation Python

Depuis la racine du dépôt sur le Raspberry Pi :

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
```

Quand `pi.bash` est lancé à distance, il ajoute automatiquement `.venv/bin` au début du `PATH` si `.venv/bin/python3` existe. Il utilise autrement le Python système déjà disponible; il n’est donc pas nécessaire d’activer manuellement le venv dans le shell SSH.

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

Les paramètres PIPI communs aux deux machines sont `PIPI_PORT` (par défaut `45875`), `PIPI_BROADCAST` et `PIPI_CLUSTER`; leurs valeurs doivent correspondre. `PIPI_LISTEN_PORT` peut différer par machine si les ports d’écoute doivent être séparés. `PIPI_DIR` est un chemin local à chaque machine, absolu ou relatif à la racine du dépôt; il n’est jamais transmis par SSH.

Les paramètres propres au Mac sont `PI_IP`, `PI_USER`, `PI_SSH_PORT`, `PI_PROJECT_DIR` et `MAC_RESULTS_DIR`. Le chemin `PI_PROJECT_DIR` est interprété sous le dossier personnel du compte Pi. `MAC_RESULTS_DIR` est le chemin local que le Mac ouvre à la fin.

Les paramètres propres au Pi sont `SCRAPPING_MAC_USER`, `SCRAPPING_SSH_PORT` et `SCRAPPING_DEST`; ils règlent le compte SSH vers le Mac, le port et le chemin distant de réception. `SCRAPPING_DEST` et `MAC_RESULTS_DIR` doivent désigner le même dossier de résultats, exprimé selon le système de chaque machine. Le chemin distant doit être simple, sans espaces ni caractères spéciaux. `PI_USER`/`PI_SSH_PORT` configurent le SSH Mac vers Pi; les variables `SCRAPPING_*` configurent le SSH/SCP Pi vers Mac.

Le modèle [`config.example.env`](config.example.env) répertorie les valeurs par défaut. Copiez-le vers un `config.local.env` sur chaque machine et adaptez les paramètres PIPI communs. Sur le Mac, exportez le fichier avant le lancement :

```bash
cp config.example.env config.local.env
# Modifiez config.local.env, puis :
set -a
source config.local.env
set +a
```

Sur le Pi, `pi.bash` charge et exporte automatiquement son fichier `config.local.env`, même quand il est lancé par SSH non interactif. Le fichier local du Pi peut contenir ses propres valeurs pour `PIPI_DIR` et `SCRAPPING_*`; ces paramètres locaux, ainsi que `MAC_RESULTS_DIR`, ne sont pas envoyés dans la commande SSH. Les fichiers réels sont ignorés par Git. Ne mettez jamais de mot de passe, clé privée ou jeton dans ce fichier.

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

`all` exécute la réussite puis les scénarios d’erreur attendus, dont un essai ciblé de `PIPI_DIR` hors du dépôt. `benchmark` répète cinq fois le pipeline local. Le banc utilise de vraies annonces UDP sur la boucle locale, mais remplace le transfert par une copie locale. Ces tests ne valident ni SSH/SCP entre les deux machines ni le Raspberry Pi. Les commandes et limites sont décrites dans [tests-locaux](docs/scripts/tests-locaux.md).

## Validation de la présentation et état de cette branche

Lors de notre présentation à l’enseignante, nous avons validé physiquement sur le Raspberry Pi 5 sous Raspberry Pi OS ARM64 la communication Ethernet avec le MacBook Pro, la découverte PIPI par UDP, le lancement distant par SSH, le transfert SCP, le pipeline complet et la vérification SHA-256 des fichiers reçus. La démonstration a fonctionné.

Après correction du test PIPI_DIR et résolution locale des conflits avec `main`, `bash tests/local/run.sh pipi-dir` et `bash tests/local/run.sh all` ont réussi sur macOS Apple Silicon (code de retour 0). `all` valide les annonces UDP sur la boucle locale, le parcours normal et quatre erreurs simulées; le transfert reste une copie locale. Cette branche n’a pas été retestée physiquement sur le Pi ni par un transfert SCP réel. Le détail des deux niveaux de validation figure dans [tests-locaux](docs/scripts/tests-locaux.md).

## Limites connues

- Un essai local de transfert par copie ne prouve pas l’accès SSH/SCP ni l’intégrité d’un transfert réel entre machines.
- L’exécution complète dépend du réseau, de l’accès au site source, de SSH activé sur le Mac et de clés d’hôte approuvées.
- `script_tr.sh` utilise des options `ps` qui peuvent varier entre Linux et macOS; il est historique et n’est pas requis pour le pipeline.
- La découverte PIPI est destinée à un réseau local de confiance; ses annonces UDP ne sont pas authentifiées.
- Les requêtes des pages produit et de la page de fiche PDF n’ont pas de délai d’attente explicite; le téléchargement du fichier PDF, lui, utilise un délai de 30 secondes.
- Le worker de téléchargement réutilise la variable globale `url`; plusieurs threads peuvent donc lire une URL modifiée par le parcours principal. La gestion des erreurs réseau et JSON est partielle, et les sélecteurs dépendent du HTML courant de LCSC.
- Les essais physiques doivent être répétés sur le Pi après toute modification du pipeline ou de la configuration réseau.

## Contributions

Matisse Rhéaume-Viale a principalement réalisé les scripts Bash, l’orchestration Linux/macOS, les communications entre machines, PIPI, ECHO et le pipeline de traitement/validation. Faïçal Olaladé Agnila Akibou a principalement réalisé le programme Python d’extraction, l’extraction des données, le téléchargement des fiches techniques et la génération du classeur. Nous avons utilisé Git et GitHub pour collaborer et conserver l’historique. Les attributions incertaines des fichiers historiques ne sont pas déduites de leur seul contenu.

## Licence

Notre travail original est distribué conjointement par Matisse Rhéaume-Viale et Faïçal Olaladé Agnila Akibou sous licence MIT; consultez [LICENSE](LICENSE). Les fiches techniques, pages de référence et autres documents de tiers conservent leurs licences et droits respectifs.

## Documentation détaillée

- [ECHO](docs/scripts/ECHO.md)
- [PIPI](docs/scripts/PIPI.md)
- [Lanceur Mac](docs/scripts/mac.bash.md)
- [Lanceur Raspberry Pi](docs/scripts/pi.bash.md)
- [Tests locaux](docs/scripts/tests-locaux.md)
- [Rapport final (PDF)](docs/rapport/rapport.pdf)
- [Source LaTeX du rapport](docs/rapport/rapport.tex)
- [Index des scripts](docs/scripts/)
