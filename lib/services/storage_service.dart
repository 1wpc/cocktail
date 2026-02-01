
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class StorageService {
  static const String _dbName = 'cocktail_bar.db';
  static const String _tableName = 'ingredients';
  static const String _translationTable = 'translations';
  static const String _imageTable = 'images';
  
  Database? _database;

  Future<void> init() async {
    if (_database != null) return;
    
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    _database = await openDatabase(
      path,
      version: 3,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE $_tableName(name TEXT PRIMARY KEY)',
        );
        await db.execute(
          'CREATE TABLE $_translationTable(source TEXT PRIMARY KEY, target TEXT)',
        );
        await db.execute(
          'CREATE TABLE $_imageTable(name TEXT PRIMARY KEY, url TEXT)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'CREATE TABLE IF NOT EXISTS $_translationTable(source TEXT PRIMARY KEY, target TEXT)',
          );
        }
        if (oldVersion < 3) {
          await db.execute(
            'CREATE TABLE IF NOT EXISTS $_imageTable(name TEXT PRIMARY KEY, url TEXT)',
          );
        }
      },
    );
  }

  // ... Ingredients methods ...

  Future<String?> getImageUrl(String name) async {
    final db = _database;
    if (db == null) return null;

    final List<Map<String, dynamic>> maps = await db.query(
      _imageTable,
      where: 'name = ?',
      whereArgs: [name],
    );
    
    if (maps.isNotEmpty) {
      return maps.first['url'] as String;
    }
    return null;
  }

  Future<void> saveImageUrl(String name, String url) async {
    final db = _database;
    if (db == null) return;

    await db.insert(
      _imageTable,
      {'name': name, 'url': url},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ... Ingredients methods ...

  Future<String?> getTranslation(String source) async {
    final db = _database;
    if (db == null) return null;

    final List<Map<String, dynamic>> maps = await db.query(
      _translationTable,
      where: 'source = ?',
      whereArgs: [source],
    );
    
    if (maps.isNotEmpty) {
      return maps.first['target'] as String;
    }
    return null;
  }

  Future<void> saveTranslation(String source, String target) async {
    final db = _database;
    if (db == null) return;

    await db.insert(
      _translationTable,
      {'source': source, 'target': target},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<String>> getSavedIngredients() async {
    final db = _database;
    if (db == null) return [];

    final List<Map<String, dynamic>> maps = await db.query(_tableName);
    return List.generate(maps.length, (i) {
      return maps[i]['name'] as String;
    });
  }

  Future<void> addIngredient(String ingredient) async {
    final db = _database;
    if (db == null) return;

    await db.insert(
      _tableName,
      {'name': ingredient},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> removeIngredient(String ingredient) async {
    final db = _database;
    if (db == null) return;

    await db.delete(
      _tableName,
      where: 'name = ?',
      whereArgs: [ingredient],
    );
  }
  
  Future<bool> hasIngredient(String ingredient) async {
    final db = _database;
    if (db == null) return false;

    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: 'name = ?',
      whereArgs: [ingredient],
    );
    return maps.isNotEmpty;
  }
}
