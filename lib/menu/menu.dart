import 'dart:io';

import '../logger/logger_service.dart';
import '../models/software.dart';
import '../repository/repository.dart';
import '../services/software_service.dart';
import '../storage/binary_storage.dart';

class Menu {
  final SoftwareService service;
  final LoggerService logger;

  Menu(this.service, this.logger);

  Future<void> run() async {
    logger.log(ActionType.start, 'Приложение запущено');
    var isRunning = true;
    while (isRunning) {
      _printMenu();
      final choice = stdin.readLineSync()?.trim();
      try {
        switch (choice) {
          case '1':
            await _add();
            break;
          case '2':
            await _delete();
            break;
          case '3':
            await _edit();
            break;
          case '4':
            _search();
            break;
          case '5':
            _list();
            break;
          case '6':
            _stats();
            break;
          case '7':
            await _logs();
            break;
          case '8':
            await _report();
            break;
          case '0':
            logger.log(ActionType.exit, 'Приложение завершено');
            isRunning = false;
            break;
          default:
            print('Неизвестная команда');
        }
      } on ValidationException catch (e) {
        logger.log(ActionType.error, e.message);
        print('Ошибка ввода: ${e.message}');
      } on NotFoundException catch (e) {
        logger.log(ActionType.error, e.message);
        print(e.message);
      } on StorageException catch (e) {
        logger.log(ActionType.error, e.message);
        print('Ошибка хранилища: ${e.message}');
      } catch (e) {
        logger.log(ActionType.error, e.toString());
        print('Ошибка: $e');
      }
    }
  }

  void _printMenu() {
    print('''
\n===== КАТАЛОГ ПРОГРАММНОГО ОБЕСПЕЧЕНИЯ =====
1. Добавить программу
2. Удалить программу по ID
3. Редактировать программу
4. Поиск программ
5. Показать все с сортировкой
6. Статистика
7. Показать логи
8. Асинхронный отчёт, изолят
0. Выход
Объектов: ${service.repository.count} | Последний ID: ${service.repository.lastId ?? '-'}
Выберите действие: 
''');
  }

  Future<void> _add() async {
    final item = await service.add(
      name: _readRequired('Название'),
      developer: _readRequired('Разработчик'),
      version: _readDouble('Версия'),
      isLicensed: _readBool('Лицензия есть? да/нет'),
      category: _readCategory(),
      platform: _readPlatform(),
      description: _readNullable('Описание, можно пусто'),
    );
    logger.log(ActionType.add, 'Добавлена программа ID=${item.id}');
    print('Добавлено: $item');
  }

  Future<void> _delete() async {
    final id = _readInt('Введите ID');
    await service.delete(id);
    logger.log(ActionType.delete, 'Удалена программа ID=$id');
    print('Удалено');
  }

  Future<void> _edit() async {
    final id = _readInt('Введите ID');
    final old = service.getById(id);
    print('Текущее значение: $old');
    final updated = Software(
      id: id,
      name: _readRequired('Новое название'),
      developer: _readRequired('Новый разработчик'),
      version: _readDouble('Новая версия'),
      isLicensed: _readBool('Лицензия есть? да/нет'),
      category: _readCategory(),
      platform: _readPlatform(),
      description: _readNullable('Новое описание, можно пусто'),
    );
    await service.update(updated);
    logger.log(ActionType.edit, 'Изменена программа ID=$id');
    print('Изменено');
  }

  void _search() {
    final query = _readRequired('Введите строку поиска');
    final result = service.search(query);
    logger.log(ActionType.search, 'Поиск: $query, найдено: ${result.length}');
    _printItems(result);
  }

  void _list() {
    final result = service.getAllSorted();
    logger.log(ActionType.list, 'Выведен список программ, количество: ${result.length}');
    _printItems(result);
  }

  void _stats() {
    logger.log(ActionType.stats, 'Просмотр статистики');
    print(service.stats());
  }

  Future<void> _logs() async {
    final lines = await logger.getLastLines(20);
    logger.log(ActionType.viewLogs, 'Просмотр последних логов');
    print('=== ПОСЛЕДНИЕ ЛОГИ ===');
    for (final line in lines) {
      print(line);
    }
  }

  Future<void> _report() async {
    logger.log(ActionType.report, 'Запущена генерация отчёта');
    print('Отчёт генерируется...');
    final report = await service.asyncReport();
    print(report);
  }

  void _printItems(List<Software> items) {
    if (items.isEmpty) {
      print('Список пуст');
      return;
    }
    for (final item in items) {
      print(item);
    }
  }

  String _readRequired(String prompt) {
    stdout.write('$prompt: ');
    final value = stdin.readLineSync()?.trim() ?? '';
    if (value.isEmpty) throw ValidationException('$prompt не может быть пустым');
    return value;
  }

  String? _readNullable(String prompt) {
    stdout.write('$prompt: ');
    final value = stdin.readLineSync()?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  int _readInt(String prompt) {
    final value = _readRequired(prompt);
    return int.tryParse(value) ?? (throw ValidationException('Нужно ввести целое число'));
  }

  double _readDouble(String prompt) {
    final value = _readRequired(prompt).replaceAll(',', '.');
    return double.tryParse(value) ?? (throw ValidationException('Нужно ввести число'));
  }

  bool _readBool(String prompt) {
    final value = _readRequired(prompt).toLowerCase();
    if (value == 'да' || value == 'y' || value == 'yes' || value == '1') return true;
    if (value == 'нет' || value == 'n' || value == 'no' || value == '0') return false;
    throw ValidationException('Введите да или нет');
  }

  SoftwareCategory _readCategory() {
    print('Категория:');
    for (var i = 0; i < SoftwareCategory.values.length; i++) {
      print('$i. ${SoftwareCategory.values[i].name}');
    }
    final index = _readInt('Введите номер категории');
    if (index < 0 || index >= SoftwareCategory.values.length) {
      throw ValidationException('Неверная категория');
    }
    return SoftwareCategory.values[index];
  }

  PlatformType _readPlatform() {
    print('Платформа:');
    for (var i = 0; i < PlatformType.values.length; i++) {
      print('$i. ${PlatformType.values[i].name}');
    }
    final index = _readInt('Введите номер платформы');
    if (index < 0 || index >= PlatformType.values.length) {
      throw ValidationException('Неверная платформа');
    }
    return PlatformType.values[index];
  }
}
