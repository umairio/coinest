import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Web has no sqflite platform channel; point sqflite at the WASM/IndexedDB
/// backed factory instead.
void configureDatabaseFactory() {
  databaseFactory = databaseFactoryFfiWeb;
}
