# meteo_app

Application Flutter de météo utilisant l'API OpenWeatherMap.

## Fonctionnalités

- Recherche de la météo actuelle par nom de ville.
- Géolocalisation de l'utilisateur pour afficher la météo locale.
- Affichage du nom de la ville, de la température, de la description et de l'icône météo fournie par l'API.
- Sauvegarde, affichage, suppression et rechargement des villes favorites.
- Persistance des favoris avec `shared_preferences`.
- Messages d'erreur lisibles pour les cas demandés.

## Configuration de la clé API

La clé OpenWeatherMap ne doit pas être publiée dans le code.

Le projet contient le fichier [lib/local_api_key.dart](lib/local_api_key.dart) avec une valeur vide :

```dart
const String localOpenWeatherApiKey = '';
```

Pour travailler en local, vous pouvez soit remplacer temporairement cette valeur par votre clé personnelle, soit lancer l'application avec `--dart-define`.

## Lancement

Avec Flutter installé globalement :

```bash
flutter run --dart-define=OPENWEATHER_API_KEY=votre_cle_openweathermap
```

Avec le SDK Flutter local du dossier parent :

```bash
..\flutter\bin\flutter.bat run --dart-define=OPENWEATHER_API_KEY=votre_cle_openweathermap
```

## Description du rendu

J'ai réalisé une application météo Flutter connectée à OpenWeatherMap. Elle permet de rechercher une ville, d'utiliser la géolocalisation, d'afficher le résultat météo, puis de sauvegarder des villes favorites qui restent disponibles après fermeture de l'application.

Les principales difficultés concernaient la gestion des erreurs API, les permissions de localisation et la persistance locale. La clé API est passée au lancement avec `--dart-define` ou renseignée localement dans `lib/local_api_key.dart`, sans être publiée dans le dépôt.
