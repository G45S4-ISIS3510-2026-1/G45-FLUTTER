import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/session.dart';
import 'lru_cache.dart';

class _CacheEntry {
  final List<Session> value;
  final DateTime expiresAt;
  _CacheEntry(this.value, this.expiresAt);
  bool get isFresh => DateTime.now().isBefore(expiresAt);
}

// Cache-aside para listas de sesiones: LRU en memoria + TTL + respaldo en disco.
class SessionCache {
  static final SessionCache instance = SessionCache._internal();
  factory SessionCache() => instance;
  SessionCache._internal();

  static const int capacity = 16;
  static const Duration ttl = Duration(minutes: 5);

  final LruCache<String, _CacheEntry> _mem = LruCache(capacity);

  String _persistKey(String key) => 'sessioncache_$key';

  // Valor fresco en memoria. null si no hay o expiró.
  List<Session>? getFresh(String key) {
    final entry = _mem.get(key);
    if (entry == null || !entry.isFresh) return null;
    return entry.value;
  }

  // Último valor conocido aunque haya expirado.
  List<Session>? getStale(String key) => _mem.get(key)?.value;

  Future<void> put(String key, List<Session> sessions) async {
    _mem.put(key, _CacheEntry(sessions, DateTime.now().add(ttl)));
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode(sessions.map((s) => s.toJson()).toList());
      await prefs.setString(_persistKey(key), raw);
    } catch (_) {}
  }

  // Respaldo persistente a memoria (como entrada vencida) para arranque en frío.
  Future<List<Session>?> loadPersisted(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_persistKey(key));
      if (raw == null) return null;
      final List data = jsonDecode(raw);
      final list = data
          .whereType<Map<String, dynamic>>()
          .map((j) => Session.fromJson(j))
          .toList();
      _mem.put(key, _CacheEntry(list, DateTime.fromMillisecondsSinceEpoch(0)));
      return list;
    } catch (_) {
      return null;
    }
  }

  void clear() => _mem.clear();
}
