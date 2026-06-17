import 'dart:io';
import 'dart:typed_data';

class StorageException implements Exception {
  final String message;
  StorageException(this.message);
  @override
  String toString() => message;
}

typedef ToBytes<T> = Uint8List Function(T item);
typedef FromBytes<T> = T Function(Uint8List bytes);

class BinaryStorage<T> {
  final String filePath;
  final ToBytes<T> toBytes;
  final FromBytes<T> fromBytes;

  BinaryStorage({
    required this.filePath,
    required this.toBytes,
    required this.fromBytes,
  });

  Future<void> save(List<T> items) async {
    try {
      final builder = BytesBuilder();
      final header = ByteData(4)..setInt32(0, items.length, Endian.big);
      builder.add(header.buffer.asUint8List());
      for (final item in items) {
        final record = toBytes(item);
        final length = ByteData(4)..setInt32(0, record.length, Endian.big);
        builder.add(length.buffer.asUint8List());
        builder.add(record);
      }
      await File(filePath).writeAsBytes(builder.toBytes(), flush: true);
    } on FileSystemException catch (e) {
      throw StorageException('Ошибка сохранения файла: ${e.message}');
    }
  }

  Future<List<T>> load() async {
    final file = File(filePath);
    if (!await file.exists()) {
      await save(<T>[]);
      throw StorageException('Файл $filePath не найден, создан новый');
    }

    try {
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return <T>[];
      int offset = 0;
      int readInt() {
        final value = ByteData.sublistView(bytes, offset, offset + 4).getInt32(0, Endian.big);
        offset += 4;
        return value;
      }

      final count = readInt();
      final result = <T>[];
      for (var i = 0; i < count; i++) {
        final length = readInt();
        final record = Uint8List.fromList(bytes.sublist(offset, offset + length));
        offset += length;
        result.add(fromBytes(record));
      }
      return result;
    } catch (e) {
      throw StorageException('Ошибка загрузки файла: $e');
    }
  }

  Future<void> copyTo(String destinationPath) async {
    final input = File(filePath).openRead();
    final output = File(destinationPath).openWrite();
    await input.pipe(output);
  }
}
