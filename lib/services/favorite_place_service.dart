import 'package:shared_preferences/shared_preferences.dart';

class FavoritePlaceService {
  static const String _key = 'runmate_favorite_running_places';

  Future<Set<String>> loadFavoriteIds() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    return (prefs.getStringList(_key) ?? []).toSet();
  }

  Future<bool> isFavorite(String placeId) async {
    final Set<String> favorites = await loadFavoriteIds();

    return favorites.contains(placeId);
  }

  Future<Set<String>> toggleFavorite(String placeId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final Set<String> favorites = await loadFavoriteIds();

    if (favorites.contains(placeId)) {
      favorites.remove(placeId);
    } else {
      favorites.add(placeId);
    }

    await prefs.setStringList(_key, favorites.toList());

    return favorites;
  }
}
