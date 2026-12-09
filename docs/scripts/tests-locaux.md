# Environnement de tests locaux

`tests/local/run.sh` crée un dossier temporaire avec deux sous-dossiers pour simuler les nœuds `scraping` et `ia`. Chaque nœud reçoit son propre registre et sa propre identité PIPI. Le test vérifie les annonces UDP sur la boucle locale.

Les modes sont `normal`, `corruption`, `transfert-echec`, `noeud-indisponible`, `dependance-manquante`, `benchmark` et `all`. Les fichiers temporaires sont supprimés à la fin; l’option `--keep` les conserve pour examiner les journaux. Les dépendances de test sont inscrites dans `tests/local/requirements.txt`.

Le mode de transfert local copie les fichiers au lieu d’utiliser SSH/SCP et le dit explicitement. Les scénarios locaux du soir ont couvert la réussite et les quatre erreurs. Cinq temps mesurés avec la version originale de `main.py` étaient 4, 5, 4, 5 et 5 secondes, soit 4,6 secondes en moyenne. Les essais physiques entre le Pi et le Mac faits cet après-midi sont antérieurs aux changements du soir; la version actuelle doit être retestée sur le Pi 5.
