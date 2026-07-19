import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LocalFavoritesService {
  LocalFavoritesService._();
  static final LocalFavoritesService instance = LocalFavoritesService._();

  String _key(String uid) => 'favorites_$uid';

  Future<List<String>> getFavorites(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(uid));
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is List<dynamic>) {
      return decoded.map((e) => e.toString()).toList();
    }
    return const [];
  }

  Future<bool> isFavorite(String uid, String productId) async {
    final favorites = await getFavorites(uid);
    return favorites.contains(productId);
  }

  Future<void> toggleFavorite({
    required String uid,
    required String productId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getFavorites(uid);
    final set = current.toSet();
    if (set.contains(productId)) {
      set.remove(productId);
    } else {
      set.add(productId);
    }
    await prefs.setString(_key(uid), jsonEncode(set.toList()));
  }

  Future<void> removeFavorite({
    required String uid,
    required String productId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getFavorites(uid);
    current.removeWhere((e) => e == productId);
    await prefs.setString(_key(uid), jsonEncode(current));
  }
}
