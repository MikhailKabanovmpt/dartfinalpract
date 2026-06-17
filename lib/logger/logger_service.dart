import 'dart:async';
import 'dart:io';
import 'dart:isolate';

class LogFileException implements Exception {
  final String message;
  LogFileException(this.message);
  @override
  String toString() => message;
}

enum ActionType { start, add, delete, edit, search, list, stats, viewLogs, report, exit, error }

class LoggerService {
  final String filePath;
  Isolate? _isolate;
  SendPort? _sendPort;

  LoggerService(this.filePath);

  Future<void> init() async {
    final receivePort = ReceivePort();
    _isolate = await Isolate.spawn(_loggerIsolate, receivePort.sendPort);
    _sendPort = await receivePort.first as SendPort;
    _sendPort!.send(filePath);
  }

  void log(ActionType action, String message) {
    try {
      final line = '[${_formatDateTime(DateTime.now())}] [${_actionName(action)}] $message';
      _sendPort?.send(line);
    } catch (e) {
      stderr.writeln('Ошибка записи лога: $e');
    }
  }

  Future<List<String>> getLastLines(int n) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return <String>[];
      final lines = await file.openRead().transform(systemEncoding.decoder).transform(const LineSplitter()).toList();
      if (lines.length <= n) return lines;
      return lines.sublist(lines.length - n);
    } catch (e) {
      throw LogFileException('Ошибка чтения логов: $e');
    }
  }

  void dispose() {
    _sendPort?.send('__STOP__');
    _isolate?.kill(priority: Isolate.immediate);
  }

  static void _loggerIsolate(SendPort mainSendPort) async {
    final port = ReceivePort();
    mainSendPort.send(port.sendPort);
    String filePath = 'logs.txt';
    await for (final message in port) {
      if (message == '__STOP__') break;
      if (message is String && message.endsWith('.txt')) {
        filePath = message;
        continue;
      }
      if (message is String) {
        try {
          await File(filePath).writeAsString('$message\n', mode: FileMode.append, flush: true);
        } catch (e) {
          stderr.writeln('Ошибка записи лога в изоляте: $e');
        }
      }
    }
  }

  static String _formatDateTime(DateTime dt) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
  }

  static String _actionName(ActionType action) {
    switch (action) {
      case ActionType.start:
        return 'START';
      case ActionType.add:
        return 'ADD';
      case ActionType.delete:
        return 'DELETE';
      case ActionType.edit:
        return 'EDIT';
      case ActionType.search:
        return 'SEARCH';
      case ActionType.list:
        return 'LIST';
      case ActionType.stats:
        return 'STATS';
      case ActionType.viewLogs:
        return 'VIEW_LOGS';
      case ActionType.report:
        return 'REPORT';
      case ActionType.exit:
        return 'EXIT';
      case ActionType.error:
        return 'ERROR';
    }
  }
}
