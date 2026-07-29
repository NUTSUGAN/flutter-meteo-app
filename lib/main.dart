import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'local_api_key.dart';

const String openWeatherApiKey = String.fromEnvironment(
  'OPENWEATHER_API_KEY',
  defaultValue: localOpenWeatherApiKey,
);

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Météo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const WeatherPage(),
    );
  }
}

class WeatherInfo {
  final String cityName;
  final double temperature;
  final String description;
  final String iconCode;

  const WeatherInfo({
    required this.cityName,
    required this.temperature,
    required this.description,
    required this.iconCode,
  });

  String get iconUrl => 'https://openweathermap.org/img/wn/$iconCode@4x.png';

  factory WeatherInfo.fromJson(Map<String, dynamic> json) {
    final weather = (json['weather'] as List).first as Map<String, dynamic>;
    final main = json['main'] as Map<String, dynamic>;

    return WeatherInfo(
      cityName: json['name'] as String,
      temperature: (main['temp'] as num).toDouble(),
      description: weather['description'] as String,
      iconCode: weather['icon'] as String,
    );
  }
}

class WeatherException implements Exception {
  final String message;

  const WeatherException(this.message);
}

class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key});

  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  final TextEditingController cityController = TextEditingController();
  final List<String> favorites = [];

  WeatherInfo? currentWeather;
  String? errorMessage;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    loadFavorites();
  }

  @override
  void dispose() {
    cityController.dispose();
    super.dispose();
  }

  Future<void> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCities = prefs.getStringList('favorite_cities') ?? [];

    setState(() {
      favorites
        ..clear()
        ..addAll(savedCities);
    });
  }

  Future<void> saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('favorite_cities', favorites);
  }

  Future<void> searchCity() async {
    final city = cityController.text.trim();

    if (city.isEmpty) {
      setState(() {
        errorMessage = 'Veuillez entrer un nom de ville.';
      });
      return;
    }

    await loadWeatherByCity(city);
  }

  Future<void> loadWeatherByCity(String city) async {
    await loadWeather(
      Uri.https('api.openweathermap.org', '/data/2.5/weather', {
        'q': city,
        'appid': openWeatherApiKey,
        'units': 'metric',
        'lang': 'fr',
      }),
    );
  }

  Future<void> loadWeatherByPosition() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw const WeatherException(
          'La localisation est désactivée. Activez-la dans les réglages.',
        );
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        throw const WeatherException(
          'La permission de localisation est nécessaire pour utiliser cette fonctionnalité.',
        );
      }

      if (permission == LocationPermission.deniedForever) {
        throw const WeatherException(
          'La localisation est bloquée. Modifiez la permission dans les réglages.',
        );
      }

      final position = await Geolocator.getCurrentPosition();

      await loadWeather(
        Uri.https('api.openweathermap.org', '/data/2.5/weather', {
          'lat': position.latitude.toString(),
          'lon': position.longitude.toString(),
          'appid': openWeatherApiKey,
          'units': 'metric',
          'lang': 'fr',
        }),
        keepLoading: true,
      );
    } on WeatherException catch (error) {
      setState(() {
        errorMessage = error.message;
      });
    } catch (_) {
      setState(() {
        errorMessage = 'Impossible de récupérer votre position. Réessayez.';
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> loadWeather(Uri uri, {bool keepLoading = false}) async {
    if (openWeatherApiKey.isEmpty) {
      setState(() {
        errorMessage =
            'Clé API manquante. Lancez l’app avec --dart-define=OPENWEATHER_API_KEY=votre_cle.';
      });
      return;
    }

    if (!keepLoading) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final jsonBody = jsonDecode(response.body) as Map<String, dynamic>;
        setState(() {
          currentWeather = WeatherInfo.fromJson(jsonBody);
          cityController.text = currentWeather!.cityName;
          errorMessage = null;
        });
        return;
      }

      if (response.statusCode == 401) {
        throw const WeatherException(
          'La clé API est invalide ou absente. Vérifiez la configuration.',
        );
      }

      if (response.statusCode == 404) {
        throw const WeatherException(
          'Ville introuvable. Vérifiez l’orthographe.',
        );
      }

      throw const WeatherException(
        'La météo est indisponible pour le moment. Réessayez dans un instant.',
      );
    } on WeatherException catch (error) {
      setState(() {
        errorMessage = error.message;
      });
    } catch (_) {
      setState(() {
        errorMessage =
            'Problème de connexion internet. Vérifiez votre réseau puis réessayez.';
      });
    } finally {
      if (mounted && !keepLoading) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> addFavorite() async {
    final weather = currentWeather;
    if (weather == null) {
      setState(() {
        errorMessage = 'Recherchez une ville avant de l’ajouter aux favoris.';
      });
      return;
    }

    final alreadySaved = favorites.any(
      (city) => city.toLowerCase() == weather.cityName.toLowerCase(),
    );

    if (alreadySaved) {
      setState(() {
        errorMessage = '${weather.cityName} est déjà sauvegardée.';
      });
      return;
    }

    setState(() {
      favorites.add(weather.cityName);
      errorMessage = null;
    });
    await saveFavorites();
  }

  Future<void> removeFavorite(String city) async {
    setState(() {
      favorites.remove(city);
    });
    await saveFavorites();
  }

  void closeError() {
    setState(() {
      errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FF),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 28, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Météo',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF1F2633),
                    ),
                  ),
                  const SizedBox(height: 28),
                  buildSearchBlock(),
                  if (errorMessage != null) buildErrorMessage(),
                  const SizedBox(height: 28),
                  if (isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (currentWeather != null)
                    buildWeatherCard(currentWeather!),
                  const SizedBox(height: 26),
                  buildFavoritesSection(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildSearchBlock() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 58,
                child: TextField(
                  controller: cityController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => searchCity(),
                  decoration: const InputDecoration(
                    labelText: 'Rechercher une ville',
                    hintText: 'Rechercher une ville',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: Color(0xFF356D9F),
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 44,
              height: 44,
              child: IconButton.filled(
                onPressed: isLoading ? null : loadWeatherByPosition,
                icon: const Icon(Icons.my_location),
                tooltip: 'Utiliser ma position',
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFF356D9F),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 42,
          child: ElevatedButton(
            onPressed: isLoading ? null : searchCity,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF356D9F),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
            ),
            child: const Text('Rechercher'),
          ),
        ),
      ],
    );
  }

  Widget buildErrorMessage() {
    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFD8D6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFC63131)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              errorMessage!,
              style: const TextStyle(
                color: Color(0xFFC63131),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            onPressed: closeError,
            icon: const Icon(Icons.close, color: Color(0xFFC63131)),
            tooltip: 'Fermer',
          ),
        ],
      ),
    );
  }

  Widget buildWeatherCard(WeatherInfo weather) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          elevation: 2,
          color: const Color(0xFFF4F6FC),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
            child: Column(
              children: [
                Text(
                  weather.cityName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1F2633),
                  ),
                ),
                const SizedBox(height: 14),
                Image.network(
                  weather.iconUrl,
                  width: 88,
                  height: 88,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 58,
                      height: 58,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFF7043),
                        shape: BoxShape.circle,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 6),
                Text(
                  '${weather.temperature.toStringAsFixed(1)}°C',
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF141824),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  weather.description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Color(0xFF4F5663),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 38,
          child: OutlinedButton.icon(
            onPressed: addFavorite,
            icon: const Icon(Icons.bookmark_add_outlined, size: 18),
            label: const Text('Sauvegarder cette ville'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF356D9F),
              side: const BorderSide(color: Color(0xFF9FA8B5)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget buildFavoritesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Villes sauvegardées',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333A45),
          ),
        ),
        const SizedBox(height: 16),
        if (favorites.isEmpty)
          const Text(
            'Aucune ville sauvegardée.',
            style: TextStyle(color: Color(0xFFB5BAC5)),
          )
        else
          ...favorites.map(
            (city) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F6FC),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: ListTile(
                title: Text(city),
                leading: const Icon(Icons.location_city, size: 20),
                onTap: () => loadWeatherByCity(city),
                trailing: IconButton(
                  onPressed: () => removeFavorite(city),
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Supprimer',
                ),
              ),
            ),
          ),
      ],
    );
  }
}
