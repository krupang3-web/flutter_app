import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/cry_insight_model.dart';

/// Persistent local storage for cry analysis history.
///
/// Uses SharedPreferences to store structured [CryInsightModel] entries.
/// Provides deduplication (5-second window) and session-based grouping.
class HistoryRepository {
  static const String _storageKey = 'cry_history_v2';
  static const int _maxEntries = 200;

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _preferences async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // ── Write ─────────────────────────────────────────────────────────────────

  /// Save a new cry insight entry. Returns false if deduplicated (within 5s).
  Future<bool> saveEntry(CryInsightModel insight) async {
    final prefs = await _preferences;
    final entries = await getAll();

    // Deduplication: skip if an entry within 5 seconds already exists
    if (entries.isNotEmpty) {
      final latest = entries.first;
      final diff = insight.timestamp.difference(latest.timestamp).inSeconds.abs();
      if (diff < 5) return false;
    }

    final jsonList = entries.map((e) => jsonEncode(e.toJson())).toList();
    jsonList.insert(0, jsonEncode(insight.toJson()));

    // Cap at max entries
    while (jsonList.length > _maxEntries) {
      jsonList.removeLast();
    }

    await prefs.setStringList(_storageKey, jsonList);
    return true;
  }

  // ── Read ──────────────────────────────────────────────────────────────────

  /// Get all stored history entries, newest first.
  Future<List<CryInsightModel>> getAll() async {
    final prefs = await _preferences;
    final raw = prefs.getStringList(_storageKey) ?? [];
    return raw.map((s) {
      try {
        return CryInsightModel.fromJson(
            jsonDecode(s) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    }).whereType<CryInsightModel>().toList();
  }

  /// Get entries for a specific monitoring session.
  Future<List<CryInsightModel>> getBySession(String sessionId) async {
    final all = await getAll();
    return all.where((e) => e.sessionId == sessionId).toList();
  }

  /// Get entries grouped by session ID.
  Future<Map<String, List<CryInsightModel>>> getGroupedBySession() async {
    final all = await getAll();
    final grouped = <String, List<CryInsightModel>>{};
    for (final entry in all) {
      final key = entry.sessionId.isNotEmpty ? entry.sessionId : 'ungrouped';
      grouped.putIfAbsent(key, () => []).add(entry);
    }
    return grouped;
  }

  /// Get the N most recent entries.
  Future<List<CryInsightModel>> getRecent({int count = 10}) async {
    final all = await getAll();
    return all.take(count).toList();
  }

  // ── Delete ────────────────────────────────────────────────────────────────

  Future<void> clear() async {
    final prefs = await _preferences;
    await prefs.remove(_storageKey);
  }

  /// Delete entries older than the given duration.
  Future<void> pruneOlderThan(Duration age) async {
    final cutoff = DateTime.now().subtract(age);
    final all = await getAll();
    final kept = all.where((e) => e.timestamp.isAfter(cutoff)).toList();
    final prefs = await _preferences;
    await prefs.setStringList(
      _storageKey,
      kept.map((e) => jsonEncode(e.toJson())).toList(),
    );
  }
}
