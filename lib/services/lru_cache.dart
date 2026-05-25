import 'dart:collection';

class LruCache<K, V> {
  final int capacity;

  final _cache = LinkedHashMap<K, V>();

  LruCache(this.capacity);

  //----------------------------------
  // GET
  //----------------------------------
  V? get(K key) {
    if (!_cache.containsKey(key)) return null;

    final value = _cache.remove(key)!;

    // mover al final = más reciente
    _cache[key] = value;

    return value;
  }

  //----------------------------------
  // PUT
  //----------------------------------
  void put(K key, V value) {
    if (_cache.containsKey(key)) {
      _cache.remove(key);
    }

    _cache[key] = value;

    // eliminar least recently used
    if (_cache.length > capacity) {
      final oldestKey = _cache.keys.first;
      _cache.remove(oldestKey);
    }
  }

  //----------------------------------
  // VALUES
  //----------------------------------
  List<V> get values => _cache.values.toList();

  //----------------------------------
  // CLEAR
  //----------------------------------
  void clear() {
    _cache.clear();
  }
}