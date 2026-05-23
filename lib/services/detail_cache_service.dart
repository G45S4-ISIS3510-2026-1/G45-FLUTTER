/// Cache LRU en memoria para los detalles de historial (reservas / PQRs).
/// Guarda los últimos (maxEntries) detalles consultados para que reabrir un elemento sea instantáneo, sin volver a pegarle a Firestore o a la red.
/// Basado en RecentViewedService: remove -> insert(0) -> trim.
class DetailCacheService {
  static final DetailCacheService instance = DetailCacheService._internal();
  factory DetailCacheService() => instance;
  DetailCacheService._internal();

  static const int maxEntries = 20;

  final Map<String, Map<String, dynamic>> _entries = {};
  final List<String> _order = []; // más reciente primero

  Map<String, dynamic>? get(String id) {
    final data = _entries[id];
    if (data == null) return null;

    // Marcar como el más usado.
    _order.remove(id);
    _order.insert(0, id);
    return data;
  }

  void put(String id, Map<String, dynamic> data) {
    _entries[id] = data;

    _order.remove(id);
    _order.insert(0, id);

    if (_order.length > maxEntries) {
      final evicted = _order.removeLast();
      _entries.remove(evicted);
    }
  }

  bool contains(String id) => _entries.containsKey(id);

  void clear() {
    _entries.clear();
    _order.clear();
  }
}
