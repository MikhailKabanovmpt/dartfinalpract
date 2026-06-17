# Каталог программного обеспечения

Консольное приложение на Dart для управления коллекцией программного обеспечения.

## Предметная область

Сущность `Software` описывает программу в каталоге.

Поля:

| Поле | Тип | Описание |
|---|---|---|
| id | int | Уникальный автоинкрементный идентификатор |
| name | String | Название программы |
| developer | String | Разработчик |
| version | double | Версия программы |
| isLicensed | bool | Наличие лицензии |
| category | SoftwareCategory | Категория ПО |
| platform | PlatformType | Платформа |
| description | String? | Nullable-описание |

## Enum

`SoftwareCategory`: office, development, graphics, security, multimedia.

`PlatformType`: windows, linux, macos.

## Побайтовая спецификация data.bin

Файл хранит коллекцию в бинарном формате:

| Смещение | Поле | Тип | Размер |
|---|---|---|---|
| 0 | count | int32 big-endian | 4 байта |
| 4 | recordLength | int32 big-endian | 4 байта |
| 8 | record | Software | recordLength байт |
| ... | следующие записи | Software | переменный размер |

Структура одной записи `Software`:

| Смещение | Поле | Тип | Размер |
|---|---|---|---|
| 0 | id | int32 big-endian | 4 байта |
| 4 | nameLength | int32 big-endian | 4 байта |
| 8 | name | UTF-8 | N байт |
| 8+N | developerLength | int32 big-endian | 4 байта |
| 12+N | developer | UTF-8 | M байт |
| 12+N+M | version | float64 big-endian | 8 байт |
| 20+N+M | isLicensed | bool | 1 байт |
| 21+N+M | category | enum index | 1 байт |
| 22+N+M | platform | enum index | 1 байт |
| 23+N+M | descriptionFlag | bool | 1 байт |
| 24+N+M | descriptionLength | int32 big-endian | 4 байта, если description есть |
| 28+N+M | description | UTF-8 | K байт, если description есть |

## Структура проекта

```text
software_catalog/
├── bin/main.dart
├── lib/models/identifiable.dart
├── lib/models/software.dart
├── lib/repository/repository.dart
├── lib/storage/binary_storage.dart
├── lib/logger/logger_service.dart
├── lib/services/software_service.dart
├── lib/menu/menu.dart
├── data.bin
├── logs.txt
└── README.md
```

## Запуск

```bash
dart run bin/main.dart
```

## Компиляция

```bash
dart compile exe bin/main.dart -o app
```

## Реализовано

- ООП: инкапсуляция, абстрактный класс, enum, repository.
- CRUD-операции.
- Бинарное хранение через ручную сериализацию.
- Логирование в `logs.txt` через Isolate.
- Асинхронный отчёт через Isolate.
- Чтение логов через файловый поток `openRead`.
- Копирование бинарного файла через `openRead/openWrite` в `BinaryStorage.copyTo`.
- Обработка исключений.
- 5 тестовых объектов при первом запуске.
