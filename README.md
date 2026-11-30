# Intelligent-Scrapping

Projet de fin de session en systèmes d'exploitation — Technologie de l'électronique programmable, Cégep Limoilou.

## Objectif

Développer un système distribué sur trois Raspberry Pi 5 capable de collecter des informations sur des composants électroniques, de transmettre les résultats sur un réseau local et de les exploiter à l'aide de l'intelligence artificielle.

## Architecture proposée

```mermaid
flowchart LR
    U[Utilisateur / interface Web] --> A[Pi 5 - IA]
    A <-->|Commandes et résultats| N[Pi 5 - Communication]
    N <-->|Collecte et transfert| S[Pi 5 - Scraping]
    S <-->|HTTP| W[Distributeurs de composants]
```

Cette architecture est une proposition à valider en équipe. Les trois Raspberry Pi doivent communiquer entre eux.

| Module | Responsabilités | Branche |
|---|---|---|
| Intelligence artificielle | Interprétation des demandes, analyse des résultats, orchestration et interface utilisateur | `feature/ai` |
| Communication | Protocole réseau, transfert des résultats, déclenchement distant et gestion des erreurs | `feature/network` |
| Collecte | Requêtes HTTP, extraction des caractéristiques et production de données structurées | `feature/scraping` |

## État actuel

- Prototype Python dans `API_Mouser.py` interrogeant actuellement LCSC avec Requests et BeautifulSoup.
- Copie HTML dans `Digikey.html` et script de lancement local dans `script/lancer.sh`.
- Les noms de fichiers et le script de lancement restent à harmoniser.
- Les fonctionnalités distribuées et IA sont à développer et à tester.

## Objectifs de développement

- [ ] Collecter les caractéristiques des composants électroniques.
- [ ] Exporter les résultats dans un format commun (JSON proposé).
- [ ] Transférer les résultats entre deux Pi ([issue #1](../../issues/1)).
- [ ] Déclencher le programme principal à distance ([issue #2](../../issues/2)).
- [ ] Intégrer un modèle IA local léger pour analyser les données et interpréter les demandes.
- [ ] Valider la communication et la démonstration sur les trois Pi.

## Technologies

Python, Bash, Raspberry Pi OS/Linux, Ethernet, Requests et BeautifulSoup. TCP/UDP, JSON, SQLite, llama.cpp et une interface Web sont des pistes à valider selon les besoins et les ressources disponibles.

## Installation du prototype

Sur Raspberry Pi OS, depuis le terminal :

```bash
git clone https://github.com/mistral400/Intelligent-Scrapping.git
cd Intelligent-Scrapping
sudo apt install python3-venv
python3 -m venv .venv
source .venv/bin/activate
python -m pip install requests beautifulsoup4 html5lib
python API_Mouser.py
```

Ce prototype nécessite une connexion Internet. Son fonctionnement n'est pas encore garanti : la page distante et ses sélecteurs HTML peuvent changer.

## Collaboration Git

La branche `main` sert à intégrer le code validé. Chaque membre travaille sur sa branche de fonctionnalité et propose une Pull Request vers `main`.

```bash
git fetch origin
git switch feature/ai # remplacer par sa branche
git pull --ff-only
# Modifier et tester les fichiers
git add <fichiers>
git commit -m "Description des changements"
git push -u origin feature/ai
```

Pour intégrer les changements récents de main dans sa branche :

```bash
git fetch origin
git merge origin/main
```

Résoudre les conflits éventuels, tester, puis pousser la branche. Ouvrir ensuite une Pull Request sur GitHub. Éviter les force-push sur les branches partagées et les modifications non concertées des interfaces communes.

## Conventions proposées

- Définir ensemble le format des données, les commandes réseau et les codes de retour avant l'intégration.
- Configurer les adresses IP et ports sans les imposer dans le code.
- Ne jamais publier de clés API, mots de passe ou autres secrets.
- Autoriser uniquement des commandes distantes prédéfinies et authentifiées.
- Respecter les conditions d'utilisation des sites consultés et limiter la fréquence des requêtes.
- Documenter les dépendances, les tests et les erreurs.
- Utiliser les [issues GitHub](../../issues) pour répartir les tâches et suivre leur progression.
