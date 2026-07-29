# meteo_app

Application Flutter de météo utilisant l'API OpenWeatherMap.

## Fonctionnalités

- Recherche de la météo actuelle par nom de ville.
- Géolocalisation de l'utilisateur pour afficher la météo locale.
- Affichage du nom de la ville, de la température, de la description et de l'icône météo fournie par l'API.
- Sauvegarde, affichage, suppression et rechargement des villes favorites.
- Persistance des favoris avec `shared_preferences`.
- Messages d'erreur lisibles pour les cas demandés.

## Lancement

La clé API n'est pas écrite dans le code. Lancez l'application avec :

```bash
flutter run --dart-define=OPENWEATHER_API_KEY=votre_cle_openweathermap
```

Avec le SDK local du dossier parent :

```bash
..\flutter\bin\flutter.bat run --dart-define=OPENWEATHER_API_KEY=votre_cle_openweathermap
```

## Description du rendu

J'ai réalisé une application météo Flutter connectée à OpenWeatherMap. Elle permet de rechercher une ville, d'utiliser la géolocalisation, d'afficher le résultat météo, puis de sauvegarder des villes favorites qui restent disponibles après fermeture de l'application. Les principales difficultés concernaient la gestion des erreurs API, les permissions de localisation et la persistance locale. La clé API est passée au lancement avec `--dart-define` pour éviter de la commiter dans le code.
