import 'dart:js_interop';

import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

@JS('saveRecipeBookSnapshot')
external JSPromise<JSAny?> _saveSnapshot(JSUint8Array bytes);

@JS('reportRecipeBookExportError')
external JSPromise<JSAny?> _reportError(JSString error);

Future<void> main() async {
  try {
    final factory = databaseFactoryFfiWeb;
    const name = 'recipebook.db';
    if (!await factory.databaseExists(name)) {
      throw StateError('В выбранном хранилище нет recipebook.db.');
    }
    final bytes = await factory.readDatabaseBytes(name);
    await _saveSnapshot(bytes.toJS).toDart;
  } catch (error) {
    await _reportError(error.toString().toJS).toDart;
  }
}
