import 'dart:isolate';

import '../models/software.dart';
import '../repository/repository.dart';
import '../storage/binary_storage.dart';

class ValidationException implements Exception {
  final String message;
  ValidationException(this.message);
  @override
  String toString() => message;
}

class SoftwareService {
  final Repository<Software> repository;
  final BinaryStorage<Software> storage;

  SoftwareService(this.repository, this.storage);

  Future<void> load() async {
    final items = await storage.load();
    repository.setItems(items);
  }

  Future<void> save() => storage.save(repository.getAll());

  Future<Software> add({
    required String name,
    required String developer,
    required double version,
    required bool isLicensed,
    required SoftwareCategory category,
    required PlatformType platform,
    String? description,
  }) async {
    _validateText(name, 'Название');
    _validateText(developer, 'Разработчик');
    if (version <= 0) throw ValidationException('Версия должна быть больше 0');

    final item = Software(
      id: repository.nextId,
      name: name,
      developer: developer,
      version: version,
      isLicensed: isLicensed,
      category: category,
      platform: platform,
      description: description,
    );
    repository.add(item);
    await save();
    return item;
  }

  Future<void> delete(int id) async {
    repository.remove(id);
    await save();
  }

  Future<void> update(Software item) async {
    repository.update(item.id, item);
    await save();
  }

  Software getById(int id) => repository.getById(id);

  List<Software> search(String query) {
    final lower = query.toLowerCase();
    return repository.getAll().where((s) {
      return s.name.toLowerCase().contains(lower) ||
          s.developer.toLowerCase().contains(lower) ||
          s.category.name.toLowerCase().contains(lower) ||
          s.platform.name.toLowerCase().contains(lower);
    }).toList();
  }

  List<Software> getAllSorted() {
    final list = repository.getAll();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  String stats() => buildReport(repository.getAll());

  Future<String> asyncReport() async {
    final receivePort = ReceivePort();
    await Isolate.spawn(_reportIsolate, [receivePort.sendPort, repository.getAll().map((e) => e.toMap()).toList()]);
    return await receivePort.first as String;
  }

  void seedIfEmpty() {
    if (repository.count > 0) return;
    repository.add(Software(
      id: repository.nextId,
      name: 'Microsoft Word',
      developer: 'Microsoft',
      version: 2021.0,
      isLicensed: true,
      category: SoftwareCategory.office,
      platform: PlatformType.windows,
      description: 'Текстовый редактор',
    ));
    repository.add(Software(
      id: repository.nextId,
      name: 'Visual Studio Code',
      developer: 'Microsoft',
      version: 1.99,
      isLicensed: true,
      category: SoftwareCategory.development,
      platform: PlatformType.windows,
      description: 'Редактор кода',
    ));
    repository.add(Software(
      id: repository.nextId,
      name: 'Adobe Photoshop',
      developer: 'Adobe',
      version: 25.0,
      isLicensed: true,
      category: SoftwareCategory.graphics,
      platform: PlatformType.macos,
      description: 'Графический редактор',
    ));
    repository.add(Software(
      id: repository.nextId,
      name: 'Kaspersky Antivirus',
      developer: 'Kaspersky',
      version: 21.0,
      isLicensed: true,
      category: SoftwareCategory.security,
      platform: PlatformType.windows,
      description: 'Антивирус',
    ));
    repository.add(Software(
      id: repository.nextId,
      name: 'VLC Media Player',
      developer: 'VideoLAN',
      version: 3.0,
      isLicensed: true,
      category: SoftwareCategory.multimedia,
      platform: PlatformType.linux,
      description: null,
    ));
  }

  static void _validateText(String value, String field) {
    if (value.trim().isEmpty) throw ValidationException('$field не может быть пустым');
  }

  static void _reportIsolate(List<Object?> args) {
    final sendPort = args[0] as SendPort;
    final maps = args[1] as List<dynamic>;
    final items = maps.map((m) => Software.fromMap(Map<String, Object?>.from(m as Map))).toList();
    sendPort.send(buildReport(items));
  }
}

String buildReport(List<Software> items) {
  final buffer = StringBuffer();
  buffer.writeln('=== ОТЧЁТ ПО КАТАЛОГУ ПРОГРАММНОГО ОБЕСПЕЧЕНИЯ ===');
  buffer.writeln('Всего программ: ${items.length}');
  if (items.isEmpty) return buffer.toString();

  final licensed = items.where((e) => e.isLicensed).length;
  final avgVersion = items.map((e) => e.version).reduce((a, b) => a + b) / items.length;
  buffer.writeln('Лицензионных: $licensed');
  buffer.writeln('Нелицензионных: ${items.length - licensed}');
  buffer.writeln('Средняя версия: ${avgVersion.toStringAsFixed(2)}');
  buffer.writeln('\nПо категориям:');
  for (final category in SoftwareCategory.values) {
    buffer.writeln('${category.name}: ${items.where((e) => e.category == category).length}');
  }
  buffer.writeln('\nПо платформам:');
  for (final platform in PlatformType.values) {
    buffer.writeln('${platform.name}: ${items.where((e) => e.platform == platform).length}');
  }
  return buffer.toString();
}
