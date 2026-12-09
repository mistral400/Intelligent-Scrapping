# `script/informations.sh` — informations sur un fichier

Le script prend un fichier en argument et affiche son nom, ses dates, sa taille et son empreinte SHA-256. Le pipeline rassemble ces renseignements dans le fichier `informations.txt`.

`stat` a des options différentes sur macOS et Linux. Le script détecte le système avec `uname -s`, puis utilise `stat -f` sur macOS ou `stat -c` sur Linux. Pour l’empreinte, il choisit `shasum -a 256` ou `sha256sum`.

```bash
if [ "$(uname -s)" = Darwin ]; then
    echo "Taille : $(stat -f %z "$1") octets"
else
    echo "Taille : $(stat -c %s "$1") octets"
fi
```

Le test au début confirme que le fichier existe avant de demander ses propriétés. La somme permet ensuite de vérifier que le contenu n’a pas changé pendant le transfert.
