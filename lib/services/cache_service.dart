import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/app_settings.dart';
import '../domain/entities/cache_info.dart';
import '../domain/entities/price_board.dart';

/// Local cache backed by SharedPreferences.
///
/// Only two small values are stored: the latest price board and the user
/// settings. No database is used.
class CacheService {
  CacheService(this._prefs);

  final SharedPreferences _prefs;

  static const String boardKey = 'fuel_tracker.board.v2';
  static const String boardSavedAtKey = 'fuel_tracker.board.saved_at.v2';
  static const String settingsKey = 'fuel_tracker.settings.v2';

  // ---------------------------------------------------------------------------
  // Latest price board
  // ---------------------------------------------------------------------------

  Future<void> saveBoard(PriceBoard board) async {
    await _prefs.setString(boardKey, jsonEncode(board.toJson()));
    await _prefs.setString(boardSavedAtKey, board.fetchedAt.toIso8601String());
  }

  PriceBoard? loadBoard() {
    final raw = _prefs.getString(boardKey);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return PriceBoard.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  DateTime? boardSavedAt() {
    final raw = _prefs.getString(boardSavedAtKey);
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> clearBoard() async {
    await _prefs.remove(boardKey);
    await _prefs.remove(boardSavedAtKey);
  }

  // ---------------------------------------------------------------------------
  // Settings
  // ---------------------------------------------------------------------------

  AppSettings? loadSettings() {
    final raw = _prefs.getString(settingsKey);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return AppSettings.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(settingsKey, jsonEncode(settings.toJson()));
  }

  Future<void> clearSettings() async {
    await _prefs.remove(settingsKey);
  }

  // ---------------------------------------------------------------------------
  // Info
  // ---------------------------------------------------------------------------

  CacheInfo getCacheInfo() {
    final raw = _prefs.getString(boardKey);
    if (raw == null) {
      return const CacheInfo(hasCache: false, sizeBytes: 0);
    }
    return CacheInfo(
      hasCache: true,
      savedAt: boardSavedAt(),
      sizeBytes: utf8.encode(raw).length,
    );
  }
}
