import 'package:sqflite_common/sqlite_api.dart';

import '../../../core/database/recipe_database.dart';

class SettingsRepository {
  const SettingsRepository(this._database);

  static const _table = 'app_settings';
  final RecipeDatabase _database;

  Future<Map<String, String>> getAll() async {
    final database = await _database.database;
    final rows = await database.query(_table);
    return {
      for (final row in rows) row['key'] as String: row['value'] as String,
    };
  }

  Future<void> set(String key, String value) async {
    final database = await _database.database;
    await database.insert(_table, {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
