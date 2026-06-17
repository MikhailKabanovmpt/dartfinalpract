import 'dart:convert';
import 'dart:typed_data';

import 'identifiable.dart';

enum SoftwareCategory { office, development, graphics, security, multimedia }
enum PlatformType { windows, linux, macos }

class Software extends Identifiable {
  int _id;
  String _name;
  String _developer;
  double _version;
  bool _isLicensed;
  SoftwareCategory _category;
  PlatformType _platform;
  String? _description;

  Software({
    required int id,
    required String name,
    required String developer,
    required double version,
    required bool isLicensed,
    required SoftwareCategory category,
    required PlatformType platform,
    String? description,
  })  : _id = id,
        _name = name,
        _developer = developer,
        _version = version,
        _isLicensed = isLicensed,
        _category = category,
        _platform = platform,
        _description = description;

  @override
  int get id => _id;
  set id(int value) => _id = value;

  String get name => _name;
  set name(String value) => _name = value;

  String get developer => _developer;
  set developer(String value) => _developer = value;

  double get version => _version;
  set version(double value) => _version = value;

  bool get isLicensed => _isLicensed;
  set isLicensed(bool value) => _isLicensed = value;

  SoftwareCategory get category => _category;
  set category(SoftwareCategory value) => _category = value;

  PlatformType get platform => _platform;
  set platform(PlatformType value) => _platform = value;

  String? get description => _description;
  set description(String? value) => _description = value;

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'developer': developer,
        'version': version,
        'isLicensed': isLicensed,
        'category': category.name,
        'platform': platform.name,
        'description': description,
      };

  factory Software.fromMap(Map<String, Object?> map) {
    return Software(
      id: map['id'] as int,
      name: map['name'] as String,
      developer: map['developer'] as String,
      version: map['version'] as double,
      isLicensed: map['isLicensed'] as bool,
      category: SoftwareCategory.values.firstWhere(
        (e) => e.name == map['category'],
        orElse: () => SoftwareCategory.office,
      ),
      platform: PlatformType.values.firstWhere(
        (e) => e.name == map['platform'],
        orElse: () => PlatformType.windows,
      ),
      description: map['description'] as String?,
    );
  }

  Uint8List toBytes() {
    final builder = BytesBuilder();
    _writeInt(builder, id);
    _writeString(builder, name);
    _writeString(builder, developer);
    _writeDouble(builder, version);
    builder.addByte(isLicensed ? 1 : 0);
    builder.addByte(category.index);
    builder.addByte(platform.index);
    if (description == null) {
      builder.addByte(0);
    } else {
      builder.addByte(1);
      _writeString(builder, description!);
    }
    return builder.toBytes();
  }

  factory Software.fromBytes(Uint8List bytes) {
    final reader = _ByteReader(bytes);
    final id = reader.readInt();
    final name = reader.readString();
    final developer = reader.readString();
    final version = reader.readDouble();
    final isLicensed = reader.readByte() == 1;
    final category = SoftwareCategory.values[reader.readByte()];
    final platform = PlatformType.values[reader.readByte()];
    final hasDescription = reader.readByte() == 1;
    final description = hasDescription ? reader.readString() : null;

    return Software(
      id: id,
      name: name,
      developer: developer,
      version: version,
      isLicensed: isLicensed,
      category: category,
      platform: platform,
      description: description,
    );
  }

  static void _writeInt(BytesBuilder builder, int value) {
    final data = ByteData(4)..setInt32(0, value, Endian.big);
    builder.add(data.buffer.asUint8List());
  }

  static void _writeDouble(BytesBuilder builder, double value) {
    final data = ByteData(8)..setFloat64(0, value, Endian.big);
    builder.add(data.buffer.asUint8List());
  }

  static void _writeString(BytesBuilder builder, String value) {
    final encoded = utf8.encode(value);
    _writeInt(builder, encoded.length);
    builder.add(encoded);
  }

  @override
  String toString() {
    return 'ID: $id | $name | $developer | v$version | '
        '${isLicensed ? 'Лицензия' : 'Без лицензии'} | '
        '${category.name} | ${platform.name} | '
        'Описание: ${description ?? '-'}';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Software && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class _ByteReader {
  final Uint8List bytes;
  int offset = 0;

  _ByteReader(this.bytes);

  int readByte() => bytes[offset++];

  int readInt() {
    final value = ByteData.sublistView(bytes, offset, offset + 4).getInt32(0, Endian.big);
    offset += 4;
    return value;
  }

  double readDouble() {
    final value = ByteData.sublistView(bytes, offset, offset + 8).getFloat64(0, Endian.big);
    offset += 8;
    return value;
  }

  String readString() {
    final length = readInt();
    final value = utf8.decode(bytes.sublist(offset, offset + length));
    offset += length;
    return value;
  }
}
