#!/usr/bin/env python3
# Auteur : Matisse Rhéau
import time
import echo

echo.info('ECHO — démonstration')
echo.detail('Présentation des étapes', level=1)
echo.success('Préparation terminée', level=1)
echo.warning('Opération simulée', level=1)
echo.error('Exemple d’erreur', level=1, last=True)
echo.stream('Le texte peut apparaître progressivement.')
spinner = echo.Spinner('Traitement simulé').start()
time.sleep(1)
spinner.finish(True, 'Traitement simulé terminé')
spinner = echo.Spinner('Autre traitement simulé').start()
time.sleep(1)
spinner.finish(False, 'Échec simulé')
