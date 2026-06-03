import 'lru_cache.dart';

// Cache LRU en memoria para los detalles de historial (reservas / PQRs).
class DetailCacheService {
  static final DetailCacheService instance = DetailCacheService._internal();
  factory DetailCacheService() => instance;
  DetailCacheService._internal();

  static const int maxEntries = 20;

  final LruCache<String, Map<String, dynamic>> _cache = LruCache(maxEntries);

  Map<String, dynamic>? get(String id) => _cache.get(id);

  void put(String id, Map<String, dynamic> data) => _cache.put(id, data);

  void clear() => _cache.clear();
}
