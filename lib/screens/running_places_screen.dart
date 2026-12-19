import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../models/running_place.dart';
import '../services/auth_service.dart';
import '../services/favorite_place_service.dart';
import '../services/google_places_service.dart';
import '../services/running_place_service.dart';
import 'running_place_detail_screen.dart';

class RunningPlacesScreen extends StatefulWidget {
  const RunningPlacesScreen({super.key});

  @override
  State<RunningPlacesScreen> createState() => _RunningPlacesScreenState();
}

class _RunningPlacesScreenState extends State<RunningPlacesScreen> {
  final searchController = TextEditingController();
  final googlePlaces = GooglePlacesService();
  final localPlaces = const RunningPlaceService();
  final favorites = FavoritePlaceService();
  final auth = AuthService();

  List<RunningPlace> results = const [];
  Set<String> favoriteIds = const {};
  bool loading = false;
  bool locating = false;
  bool usedLocalFallback = false;
  double? latitude;
  double? longitude;
  String? error;

  @override
  void initState() {
    super.initState();
    results = localPlaces.places.take(6).toList();
    loadFavorites();
  }

  Future<void> loadFavorites() async {
    final values = await favorites.loadFavoriteIds();
    if (mounted) setState(() => favoriteIds = values);
  }

  Future<void> search() async {
    final query = searchController.text.trim();
    if (query.length < 2 || loading) return;
    setState(() {
      loading = true;
      error = null;
      usedLocalFallback = false;
    });
    try {
      await auth.ensureUser();
      final values = await googlePlaces.search(
        query: query,
        latitude: latitude,
        longitude: longitude,
      );
      if (!mounted) return;
      setState(() {
        results = values;
        loading = false;
        if (values.isEmpty) error = 'Google found no matching running places.';
      });
    } catch (_) {
      final fallback = localPlaces.filterPlaces(query: query);
      if (!mounted) return;
      setState(() {
        results = fallback;
        loading = false;
        usedLocalFallback = true;
        error = fallback.isEmpty
            ? 'Google Places is unavailable and the offline catalogue has no match.'
            : 'Google Places is unavailable. Showing offline RunMate places.';
      });
    }
  }

  Future<void> useLocation() async {
    if (locating) return;
    setState(() => locating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw StateError('Location permission is unavailable.');
      }
      final position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        latitude = position.latitude;
        longitude = position.longitude;
        locating = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => locating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to use current location.')),
      );
    }
  }

  Future<void> toggleFavorite(RunningPlace place) async {
    final values = await favorites.toggleFavorite(place.id);
    if (mounted) setState(() => favoriteIds = values);
  }

  Future<void> openDetails(RunningPlace place) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RunningPlaceDetailScreen(place: place)),
    );
    await loadFavorites();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Find Running Places')),
    body: Column(
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF00F5A0), Color(0xFF00D9F5)],
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Search Google Places across Malaysia',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'Results show Google place name, address and public rating.',
                style: TextStyle(color: Colors.black87),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => search(),
                  decoration: const InputDecoration(
                    hintText: 'Penang, Kedah, KLCC Park...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'Search Google Places',
                onPressed: loading ? null : search,
                icon: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.search),
              ),
              IconButton(
                tooltip: 'Bias results to my location',
                onPressed: locating ? null : useLocation,
                icon: Icon(
                  latitude == null ? Icons.my_location : Icons.location_on,
                  color: latitude == null ? Colors.white70 : Colors.greenAccent,
                ),
              ),
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
            child: Text(
              error!,
              style: TextStyle(
                color: usedLocalFallback ? Colors.orangeAccent : Colors.white70,
              ),
            ),
          ),
        const SizedBox(height: 10),
        if (!loading && results.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${results.length} place${results.length == 1 ? '' : 's'} found',
                style: const TextStyle(color: Colors.white60),
              ),
            ),
          ),
        Expanded(
          child: results.isEmpty && !loading
              ? const Center(child: Text('No places found. Try another area.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  itemCount: results.length,
                  itemBuilder: (context, index) => placeCard(results[index]),
                ),
        ),
      ],
    ),
  );

  Widget placeCard(RunningPlace place) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: ListTile(
      contentPadding: const EdgeInsets.all(16),
      onTap: () => openDetails(place),
      leading: CircleAvatar(
        backgroundColor: Colors.cyanAccent,
        foregroundColor: Colors.black,
        child: Icon(place.isGooglePlace ? Icons.place : Icons.route),
      ),
      title: Text(
        place.name,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 5),
          Text(place.address.isNotEmpty ? place.address : place.fullLocation),
          const SizedBox(height: 7),
          Row(
            children: [
              Icon(
                place.rating > 0 ? Icons.star : Icons.info_outline,
                size: 17,
                color: place.rating > 0 ? Colors.amber : Colors.white54,
              ),
              const SizedBox(width: 4),
              Text(
                place.rating > 0
                    ? '${place.rating.toStringAsFixed(1)} (${place.ratingCount} ratings)'
                    : 'No Google rating available',
              ),
            ],
          ),
        ],
      ),
      trailing: IconButton(
        onPressed: () => toggleFavorite(place),
        icon: Icon(
          favoriteIds.contains(place.id)
              ? Icons.favorite
              : Icons.favorite_border,
          color: favoriteIds.contains(place.id)
              ? Colors.redAccent
              : Colors.white54,
        ),
      ),
    ),
  );
}
