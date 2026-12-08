import 'database_factory_initializer_stub.dart'
    if (dart.library.io) 'database_factory_initializer_io.dart'
    if (dart.library.js_interop) 'database_factory_initializer_web.dart' as platform;

Future<void> initializeDatabaseFactory() => platform.initializeDatabaseFactory();
