import '../lib/logger/logger_service.dart';
import '../lib/menu/menu.dart';
import '../lib/models/software.dart';
import '../lib/repository/repository.dart';
import '../lib/services/software_service.dart';
import '../lib/storage/binary_storage.dart';

Future<void> main() async {
  final logger = LoggerService('logs.txt');
  await logger.init();

  final repository = Repository<Software>();
  final storage = BinaryStorage<Software>(
    filePath: 'data.bin',
    toBytes: (software) => software.toBytes(),
    fromBytes: (bytes) => Software.fromBytes(bytes),
  );
  final service = SoftwareService(repository, storage);

  try {
    await service.load();
  } on StorageException catch (e) {
    logger.log(ActionType.start, e.message);
  }

  service.seedIfEmpty();
  await service.save();

  final menu = Menu(service, logger);
  await menu.run();
  logger.dispose();
}
