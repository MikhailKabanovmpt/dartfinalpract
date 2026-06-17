import '../models/identifiable.dart';

class NotFoundException implements Exception {
  final String message;
  NotFoundException(this.message);
  @override
  String toString() => message;
}

class Repository<T extends Identifiable> {
  final Map<int, T> _items = {};
  int _nextId = 1;

  int get nextId => _nextId;
  int get count => _items.length;
  int? get lastId => _items.isEmpty ? null : _items.keys.reduce((a, b) => a > b ? a : b);

  void setItems(List<T> items) {
    _items.clear();
    for (final item in items) {
      _items[item.id] = item;
    }
    _nextId = _items.isEmpty ? 1 : _items.keys.reduce((a, b) => a > b ? a : b) + 1;
  }

  T add(T item) {
    _items[item.id] = item;
    if (item.id >= _nextId) _nextId = item.id + 1;
    return item;
  }

  void remove(int id) {
    if (!_items.containsKey(id)) {
      throw NotFoundException('Объект с ID=$id не найден');
    }
    _items.remove(id);
  }

  void update(int id, T item) {
    if (!_items.containsKey(id)) {
      throw NotFoundException('Объект с ID=$id не найден');
    }
    _items[id] = item;
  }

  T getById(int id) {
    final item = _items[id];
    if (item == null) {
      throw NotFoundException('Объект с ID=$id не найден');
    }
    return item;
  }

  List<T> getAll() => _items.values.toList();
}
