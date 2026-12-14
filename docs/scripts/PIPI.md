# Protocole PIPI

PIPI découvre le Raspberry Pi qui exécute le scraping et le Mac qui reçoit les résultats. `script.sh` contient le service Python utilisé par les deux systèmes. Chaque nœud diffuse une annonce UDP périodique et conserve son propre registre JSON local nommé `pipi`. PIPI ne transfère aucun fichier : le transfert et la vérification utilisent ensuite SSH/SCP.

## Configuration réseau

Les valeurs par défaut du code sont le port UDP `45875`, l’adresse de diffusion `255.255.255.255`, le groupe `intelligent-scrapping`, une annonce toutes les `2.0` secondes et une expiration de `8.0` secondes. Le port doit être entre 1024 et 65535; l’adresse doit être IPv4; le nom de groupe doit comprendre de 1 à 80 caractères. Dans un réseau réel, il faut choisir une diffusion joignable depuis les deux machines. Le projet ne configure pas le réseau de l’hôte.

`PIPI_PORT` remplace le port d’annonce et le port d’écoute par défaut. L’option `--port` remplace cette valeur pour un lancement. `PIPI_LISTEN_PORT` permet de choisir séparément le port local d’écoute. `PIPI_BROADCAST` / `--broadcast` choisit la destination d’annonce. `PIPI_CLUSTER` / `--cluster` identifie le groupe. `PIPI_DIR` déplace l’identité, le verrou et le registre; par défaut, ils sont placés à côté de `script.sh`. Un chemin relatif pour `PIPI_DIR` est interprété depuis la racine du dépôt; un chemin absolu est utilisé tel quel.

## Rôles et annonces

Les rôles actuels sont `receiver` (Mac) et `scraping` (Raspberry Pi). L’ancien rôle `ia` est accepté comme alias et converti en `receiver`. Au premier démarrage, il faut donner le rôle en argument; aux lancements suivants, l’identité locale le conserve. Chaque identité contient un UUID et un rôle. Les noms d’hôte proviennent de `socket.gethostname()`.

Une annonce UDP est un objet JSON compact encodé en UTF-8, limité côté réception à 2048 octets. Les champs exacts émis sont :

```json
{"protocol":"PIPI/1","cluster":"intelligent-scrapping","id":"UUID","hostname":"nom-de-machine","role":"receiver"}
```

Le destinataire valide le protocole, le groupe, l’UUID, le rôle et le nom d’hôte. Il ignore ses propres annonces et les messages mal formés. Jusqu’à 64 pairs sont conservés en mémoire. Le port source UDP fournit l’adresse IP enregistrée du pair. Aucune authentification ou signature n’est attachée aux annonces; le protocole est prévu pour un réseau local de confiance.

## Registre et états

Le fichier `pipi` est remplacé atomiquement après écriture d’un fichier temporaire. Il comprend `protocol`, `cluster`, `updated_at`, `discovery_running`, `nodes`, `missing_roles`, `duplicate_roles` et `ready`. Chaque élément de `nodes` contient `id`, `hostname`, `role`, `ip`, `status`, `last_seen` et `self`. Le registre inclut le nœud local et les pairs connus. L’adresse IP d’un pair est l’adresse source fournie avec le datagramme par `recvfrom`; ce n’est pas le port source UDP. Un pair reste dans le registre après son départ, mais son état devient `offline` après huit secondes sans annonce.

Le service marque un rôle manquant s’il ne voit aucun nœud en ligne pour ce rôle et un doublon s’il en voit plus d’un. `ready` vaut vrai uniquement si le service tourne et qu’il y a exactement un nœud en ligne de chaque rôle. À l’arrêt par SIGINT ou SIGTERM, le service ferme la socket et écrit un registre avec `discovery_running: false` et `ready: false`.

Un verrou exclusif non bloquant sur `.pipi.lock` évite deux services dans le même répertoire. Le fichier d’identité est `.pipi-identity.json`. Ces fichiers et le registre sont locaux et ignorés par Git.

## Échanges

```mermaid
sequenceDiagram
    participant Mac as Mac (receiver)
    participant Pi as Raspberry Pi (scraping)
    participant RegM as Registre local Mac
    participant RegP as Registre local Pi
    loop Toutes les 2 secondes
        Mac->>Pi: Annonce UDP PIPI/1
        Pi->>Mac: Annonce UDP PIPI/1
        Mac->>RegM: Enregistrer le pair et recalculer les états
        Pi->>RegP: Enregistrer le pair et recalculer les états
    end
    Note over Mac,Pi: Prêt si un seul nœud de chaque rôle est en ligne
    Pi->>Mac: SSH/SCP des résultats (transport distinct de PIPI)
    Pi->>Mac: SSH pour vérifier SHA-256
```

## Disponibilité et erreurs

Le Pi attend au plus 30 secondes dans `pi.bash` que son registre soit prêt, que la découverte soit active et que la mise à jour date de 10 secondes ou moins. Le pipeline refait ces vérifications avant le scraping et avant de chercher l’adresse du Mac. La date d’expiration des pairs dans PIPI est de huit secondes; les contrôles du lanceur et du pipeline utilisent leur propre fenêtre de fraîcheur de dix secondes.

Les erreurs de diffusion sont affichées par ECHO; les messages mal formés sont ignorés. Les erreurs de configuration de port, d’adresse ou de groupe sont rejetées au démarrage. Un verrou déjà pris empêche un second service dans le même répertoire. Une absence ou un doublon de rôle laisse `ready` à faux. Le transfert SSH/SCP ne commence qu’après la découverte et possède ses propres erreurs de connexion, clé d’hôte, autorisation et intégrité. Une annonce UDP réussie ne prouve donc pas que SSH/SCP fonctionne.

## Validation connue

Lors de la présentation, la version alors présentée a été validée physiquement entre le MacBook Pro et le Raspberry Pi 5 sous Raspberry Pi OS ARM64, y compris la découverte PIPI par UDP. Les modifications ultérieures de la branche de remise n’ont pas fait l’objet d’un nouvel essai physique; les validations UDP les plus récentes sont locales sur la boucle locale.
