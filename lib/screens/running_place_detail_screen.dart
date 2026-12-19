import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/running_place.dart';
import '../services/favorite_place_service.dart';
import 'create_event_screen.dart';

class RunningPlaceDetailScreen extends StatefulWidget {
  final RunningPlace place;

  const RunningPlaceDetailScreen({super.key, required this.place});

  @override
  State<RunningPlaceDetailScreen> createState() =>
      _RunningPlaceDetailScreenState();
}

class _RunningPlaceDetailScreenState extends State<RunningPlaceDetailScreen> {
  final FavoritePlaceService favoriteService = FavoritePlaceService();

  bool isFavorite = false;
  bool isLoadingFavorite = true;

  RunningPlace get place => widget.place;

  @override
  void initState() {
    super.initState();
    loadFavoriteStatus();
  }

  Future<void> loadFavoriteStatus() async {
    final bool value = await favoriteService.isFavorite(place.id);

    if (!mounted) return;

    setState(() {
      isFavorite = value;
      isLoadingFavorite = false;
    });
  }

  Future<void> toggleFavorite() async {
    final Set<String> favorites = await favoriteService.toggleFavorite(
      place.id,
    );

    if (!mounted) return;

    setState(() {
      isFavorite = favorites.contains(place.id);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isFavorite
              ? 'Added to favorite places.'
              : 'Removed from favorite places.',
        ),
      ),
    );
  }

  Future<void> createRunHere() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CreateEventScreen(initialPlace: place)),
    );
  }

  Future<void> openExternalMap() async {
    final Uri uri = place.googleMapsUri.isNotEmpty
        ? Uri.parse(place.googleMapsUri)
        : Uri.https('www.google.com', '/maps/search/', {
            'api': '1',
            'query': '${place.latitude},${place.longitude}',
          });
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open an external map app.')),
      );
    }
  }

  Widget buildHeroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [Color(0xFF00F5A0), Color(0xFF00D9F5)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.route, color: Colors.black, size: 38),
              const Spacer(),
              IconButton(
                onPressed: isLoadingFavorite ? null : toggleFavorite,
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite ? Colors.redAccent : Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            place.name,
            style: const TextStyle(
              color: Colors.black,
              fontSize: 27,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            place.isGooglePlace
                ? 'Google Places result'
                : '${place.city}, ${place.state}',
            style: const TextStyle(color: Colors.black87, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget buildInfoCard() {
    if (place.isGooglePlace) {
      return Card(
        child: Column(
          children: [
            buildInfoTile(
              Icons.star,
              'Google Rating',
              place.rating > 0
                  ? '${place.rating.toStringAsFixed(1)} / 5 (${place.ratingCount} ratings)'
                  : 'No rating available',
            ),
            buildInfoTile(Icons.location_on_outlined, 'Address', place.address),
          ],
        ),
      );
    }
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          buildInfoTile(
            Icons.social_distance,
            'Suggested Distance',
            '${place.suggestedDistanceKm.toStringAsFixed(1)} km',
          ),
          buildInfoTile(
            Icons.signal_cellular_alt,
            'Difficulty',
            place.difficulty,
          ),
          buildInfoTile(Icons.layers_outlined, 'Surface', place.surfaceType),
          buildInfoTile(
            Icons.directions_run,
            'Suitability',
            place.beginnerLabel,
          ),
          buildInfoTile(
            Icons.light_mode_outlined,
            'Lighting',
            place.hasLighting ? 'Available' : 'Limited / Unknown',
          ),
        ],
      ),
    );
  }

  Widget buildInfoTile(IconData icon, String title, String value) {
    return ListTile(
      leading: Icon(icon, color: Colors.cyanAccent),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white60, fontSize: 13),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget buildMap() {
    final LatLng point = LatLng(place.latitude, place.longitude);

    return SizedBox(
      height: 290,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: FlutterMap(
          options: MapOptions(initialCenter: point, initialZoom: 15),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.runmate.app',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: point,
                  width: 52,
                  height: 52,
                  child: const Icon(
                    Icons.location_on,
                    size: 46,
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget buildFacilities() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF11182B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Facilities',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: place.facilities.map((facility) {
              return Chip(
                avatar: const Icon(Icons.check_circle_outline, size: 17),
                label: Text(facility),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget buildTags() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: place.tags.map((tag) {
        return Chip(label: Text('#$tag'));
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Running Place'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          buildHeroCard(),
          const SizedBox(height: 18),

          if (!place.isGooglePlace) ...[
            Text(
              place.description,
              style: const TextStyle(
                color: Colors.white70,
                height: 1.5,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 20),
          ],
          buildInfoCard(),

          const SizedBox(height: 22),

          const Text(
            'Map',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          buildMap(),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: openExternalMap,
            icon: const Icon(Icons.directions),
            label: const Text('Open in Google Maps'),
          ),

          const SizedBox(height: 22),
          if (place.facilities.isNotEmpty) buildFacilities(),

          const SizedBox(height: 20),

          if (!place.isGooglePlace && place.tags.isNotEmpty) ...[
            const Text(
              'Tags',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            buildTags(),
          ],

          const SizedBox(height: 28),

          if (!place.isGooglePlace)
            ElevatedButton.icon(
              onPressed: createRunHere,
              icon: const Icon(Icons.event_available),
              label: const Text('Create Running Event Here'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
              ),
            ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
