# Intelligent-Scrapping

https://chatgpt.com/s/t_6b0f2c064c7881919a296e600539ea02



Intelligent scrapping. 

Component_Collector/
│
├── main.py
├── composants.csv
└── scripts/
    └── lancer.sh


Je suis d'accord avec ton principe du 70/30. Je modifierais donc la répartition pour que :

- Le membre A soit principalement responsable de Python, mais réalise aussi une partie du Bash.
- Le membre B soit principalement responsable de Bash et de Linux, mais réalise aussi une partie de Python.
- Les deux puissent travailler indépendamment dès le début, avec des fichiers de test et des formats définis à l'avance.



Et surtout, on ne va pas forcer Bash à faire des tâches pour lesquelles Python est naturellement plus adapté.

# **1. Répartition selon les forces de chaque langage**

## **Membre A — Développement Python**

70 % Python · 30 % Bash

Son objectif est de construire le programme qui communique avec Mouser et traite les informations.

**Python — Travail principal**

1. Connexion à l'API Mouser.
2. Recherche des composants par référence.
3. Extraction des informations utiles (fabricant, MPN, numéro Mouser, description, URL PDF).
4. Création et mise à jour du fichier CSV.
5. Téléchargement des PDF.
6. Vérification simple des données reçues.

**Bash — Travail secondaire**

1. Créer un script pour lancer le programme Python.
2. Créer un script pour vérifier la présence des fichiers nécessaires.
3. Créer un script pour effectuer une sauvegarde locale du CSV.


## **Membre B — Administration Linux et automatisation Bash**

70 % Bash · 30 % Python

Son objectif est de construire l'environnement Linux et les mécanismes d'automatisation qui entourent le programme.

**Bash — Travail principal**

1. Préparer automatiquement les dossiers du projet.
2. Installer et vérifier les dépendances Python.
3. Créer un script de lancement automatique.
4. Planifier l'exécution périodique avec `cron`.
5. Gérer les journaux d'exécution avec les redirections (`>`, `>>`, `2>`).
6. Transférer les fichiers vers un ordinateur distant avec SSH et `rsync`.
7. Créer un script de sauvegarde et de restauration.
8. Gérer l'arrêt propre du programme et éviter plusieurs lancements simultanés.

**Python — Travail secondaire**

1. Créer un petit programme qui vérifie les PDF téléchargés.
2. Vérifier leur extension, leur signature `%PDF` et leur taille.
3. Produire un petit rapport indiquant les fichiers valides et invalides.

Ce dernier module est indépendant du collecteur : il peut fonctionner avec n'importe quel dossier de PDF de test.

# **2. Le travail des deux membres peut commencer simultanément**

C'est le point le plus important. On va utiliser des fichiers de test pour éviter toute dépendance.

**Au départ : deux environnements indépendants**

**A — Python**

- API simulée avec JSON
- Création du CSV
- Téléchargement avec URL de test
- Scripts Bash de lancement

**B — Bash**

- Arborescence de dossiers
- Installation des dépendances
- Journaux de test
- Transfert de fichiers fictifs
- Vérificateur PDF Python

**Intégration**

Les deux modules sont réunis sur le Raspberry Pi.

## **3. Répartition détaillée des tâches**

Voici comment je répartirais concrètement les responsabilités :

| Fonctionnalité                 | Responsable | Participation |
| ------------------------------ | ----------- | ------------- |
| Connexion API Mouser           | A           | B : 30 %      |
| Recherche de composants        | A           | B : 30 %      |
| Création CSV                   | A           | B : 30 %      |
| Téléchargement PDF             | A           | B : 30 %      |
| Préparation Linux              | B           | A : 30 %      |
| Automatisation Bash            | B           | A : 30 %      |
| Planification `cron`           | B           | A : 30 %      |
| Synchronisation SSH/rsync      | B           | A : 30 %      |
| Vérification des PDF en Python | B           | A : 30 %      |
| Tests et intégration           | Les deux    | Les deux      |

La colonne « participation » signifie que le deuxième membre doit comprendre, tester et modifier une partie de cette fonctionnalité, pas nécessairement refaire tout le travail.

## **4. Les scripts Bash que le membre B pourrait réaliser**

Voici les quatre scripts principaux que je retiendrais :

| Script        | Fonction                                                             |
| ------------- | -------------------------------------------------------------------- |
| `setup.sh`    | Préparer les dossiers et installer les dépendances.                  |
| `launch.sh`   | Lancer le collecteur Python et enregistrer les journaux.             |
| `schedule.sh` | Configurer l'exécution automatique avec `cron`.                      |
| `sync.sh`     | Transférer les CSV et PDF vers un ordinateur distant avec SSH/rsync. |

Le membre B devra aussi comprendre les commandes Linux utilisées, les permissions, les chemins, les processus et les redirections.

Cela représente un vrai travail d'administration et d'automatisation Linux, et pas simplement quelques commandes pour lancer Python.

## **5. Le fonctionnement final**

1. Le Raspberry Pi démarre et son environnement est préparé.
2. Bash lance le programme Python.
3. Python interroge Mouser et récupère les composants.
4. Python enregistre les informations dans `composants.csv` et télécharge les PDF.
5. Le vérificateur Python contrôle les fichiers.
6. Bash conserve les journaux et synchronise les résultats avec l'ordinateur distant.

Les deux langages ont donc des responsabilités réelles et complémentaires.

- **Python :** programmation, requêtes HTTP, API, traitement JSON, manipulation de fichiers et téléchargement.
- **Bash/Linux :** système de fichiers, processus, permissions, automatisation, planification, réseau et SSH.

Et surtout, vous n'avez pas besoin de construire une architecture logicielle énorme.

**Une dernière chose que je recommande :** faites une revue croisée à chaque étape. A doit être capable d'expliquer les scripts Bash de B, et B doit être capable d'expliquer le fonctionnement du collecteur Python de A. C'est exactement ce qui permettra de respecter ton objectif des 70/30 sans transformer le projet en deux travaux complètement séparés.

