import 'package:shared_preferences/shared_preferences.dart';

import 'auth_service.dart';

/// Favourite anime IDs, saved per logged-in user.
/// We save the ID (stable, short, unique), not the name or the whole anime:
/// titles/images can change on the server, and one request by ids gives
/// us fresh data.
class FavouritesService {
  FavouritesService._();

  static String? get _key {
    final user = AuthService.instance.currentUser;
    return user == null ? null : 'favourites_$user';
  }

  static Future<List<String>> getIds() async {
    final key = _key;
    if (key == null) return [];
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(key) ?? [];
  }

  /// Adds or removes. Returns true when the anime is now a favourite.
  static Future<bool> toggle(String id) async {
    final key = _key;
    if (key == null) return false;
    final prefs = await SharedPreferences.getInstance();
    final ids = List<String>.from(prefs.getStringList(key) ?? []);
    final nowFavourite = !ids.contains(id);
    if (nowFavourite) {
      ids.add(id);
    } else {
      ids.remove(id);
    }
    await prefs.setStringList(key, ids);
    return nowFavourite;
  }

  static Future<void> remove(String id) async {
    final key = _key;
    if (key == null) return;
    final prefs = await SharedPreferences.getInstance();
    final ids = List<String>.from(prefs.getStringList(key) ?? []);
    ids.remove(id);
    await prefs.setStringList(key, ids);
  }
}
