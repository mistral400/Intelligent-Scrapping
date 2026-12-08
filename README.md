# Intelligent-Scrapping

## Présentation

Intelligent-Scrapping est un système distribué de collecte automatisée de données techniques sur des composants électroniques provenant de LCSC.

Le projet combine la programmation Python, les scripts Bash, les communications réseau et les mécanismes de validation de fichiers sous Linux et macOS.

Projet réalisé dans le cadre du cours 243-315-LI — Introduction aux systèmes d'exploitation, au Cégep Limoilou.

## Architecture matérielle

| Équipement | Système | Rôle |
|---|---|---|
| Raspberry Pi 5 — 8 Go | Raspberry Pi OS / Linux | Scraping et orchestration |
| MacBook Pro M4 Pro | macOS | Réception et traitement des données |

## Fonctionnalités

- Découverte automatique des machines par diffusion UDP.
- Identification dynamique des adresses IPv4.
- Gestion des rôles et détection des déconnexions.
- Registre réseau JSON PIPI.
- Protection contre les instances multiples du service de découverte.
- Vérification des dépendances système et Python.
- Scraping de composants électroniques.
- Utilisation de threads et de mécanismes de synchronisation.
- Génération de fichiers Excel.
- Téléchargement des datasheets PDF.
- Collecte des métadonnées des fichiers.
- Calcul des empreintes SHA-256.
- Transfert sécurisé par SSH et SCP.
- Organisation des résultats par session.
- Vérification distante de l'intégrité des fichiers.
- Journalisation des exécutions.

## Technologies utilisées

| Technologie | Utilisation |
|---|---|
| Bash | Orchestration et automatisation |
| Python 3 | Scraping et traitement des données |
| UDP | Découverte réseau |
| TCP | Transport des communications SSH |
| SSH | Authentification et commandes distantes |
| SCP | Transfert de fichiers |
| JSON | Registre des machines |
| SHA-256 | Vérification d'intégrité |
| BeautifulSoup | Analyse HTML |
| Requests | Requêtes HTTP |
| OpenPyXL | Génération Excel |
| Threading | Exécution concurrente |

## Structure du projet

```text
Intelligent-Scrapping/
├── README.md
├── main.py
├── liens.txt
├── script.sh
├── pipeline.sh
├── pipi
├── script/
│   ├── verifier.sh
│   ├── lancer.sh
│   ├── informations.sh
│   └── transfert.sh
├── PDF/
├── Composanto.xlsx
├── logs/
└── resultats/
```

Les fichiers de résultats, les journaux et le registre PIPI sont générés pendant l'exécution.

## Installation

Installer les dépendances sur le Raspberry Pi :

```bash
sudo apt update

sudo apt install -y \
    python3 \
    python3-requests \
    python3-bs4 \
    python3-html5lib \
    python3-openpyxl \
    openssh-client \
    coreutils
```

Vérifier l'environnement :

```bash
bash script/verifier.sh
```

Le Mac doit avoir le service de connexion à distance SSH activé. Une authentification SSH par clé doit être configurée et la clé d'hôte doit être approuvée.

## Utilisation

### 1. Démarrer la découverte sur le Mac

```bash
cd ~/Code/Intelligent-Scrapping
bash script.sh ia
```

### 2. Démarrer la découverte sur le Raspberry Pi

```bash
cd ~/Intelligent-Scrapping
bash script.sh scraping
```

### 3. Exécuter le pipeline

Dans un deuxième terminal sur le Raspberry Pi :

```bash
cd ~/Intelligent-Scrapping
chmod +x pipeline.sh
./pipeline.sh
```

## Étapes du pipeline

1. Vérification des dépendances.
2. Validation de l'état du réseau.
3. Exécution du programme Python.
4. Validation des résultats Excel et PDF.
5. Collecte des fichiers et métadonnées.
6. Génération et vérification locale des empreintes SHA-256.
7. Transfert des résultats vers le Mac.
8. Vérification distante des empreintes SHA-256.

Chaque session possède un identifiant composé de la date, de l'heure et du PID du processus.

## Résultats expérimentaux

Test réalisé le 8 décembre 2026 sur un Raspberry Pi 5.

| Mesure | Résultat observé |
|---|---:|
| Durée du scraping isolé | 5,545 s |
| Durée du pipeline initial | 13 s |
| Composants récupérés | 4/4 |
| Datasheets téléchargées | 4/4 |
| Fichiers Excel générés | 1 |
| Volume des PDF | Environ 11 Mio |
| Vérifications SHA-256 locales | 6/6 |

Ces mesures correspondent à la version initiale du pipeline à sept étapes. Les performances de la version incluant la vérification distante doivent être mesurées séparément.

## Organisation des résultats

Les résultats sont transmis dans un dossier unique sur le Mac :

```text
~/Intelligent-Scrapping/resultats/<SESSION>/
├── Composanto.xlsx
├── informations.txt
├── SHA256SUMS.txt
└── PDF/
```

Les journaux d'exécution sont conservés localement sur le Raspberry Pi dans le dossier `logs/`.

## Sécurité et limitations

Les transferts utilisent SSH avec authentification par clé. Les empreintes SHA-256 permettent de détecter les modifications ou corruptions des fichiers après leur transfert.

La découverte UDP est destinée à un réseau local de confiance. Elle ne constitue pas un mécanisme d'authentification cryptographique.

Le scraping dépend de la disponibilité de LCSC et de la stabilité de sa structure HTML.

## Répartition du travail

### Matisse Rhéaume-Viale

- Administration Linux.
- Programmation Bash.
- Communications réseau.
- Découverte automatique des machines.
- Gestion des fichiers et métadonnées.
- Transferts SSH/SCP.
- Vérification d'intégrité.
- Orchestration et intégration du système.

### Collaborateur

- Développement Python.
- Scraping des composants.
- Extraction des informations techniques.
- Programmation multithread.
- Génération Excel.
- Téléchargement des datasheets.

## Contexte pédagogique

Ce projet met en application les concepts de processus, de threads, de synchronisation, de systèmes de fichiers, de permissions, de communications réseau et d'automatisation étudiés dans le cours d'introduction aux systèmes d'exploitation.
