import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config.dart';
import 'package:flutter/foundation.dart';

class OfflineService {
  static Database? _database;
  final _storage = const FlutterSecureStorage();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    String path = join(await getDatabasesPath(), 'shmms_offline.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE offline_attendance(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id TEXT,
            meal_type TEXT,
            method TEXT,
            timestamp TEXT
          )
        ''');
      },
    );
  }

  Future<void> saveAttendance(String userId, String mealType, String method) async {
    final db = await database;
    await db.insert('offline_attendance', {
      'user_id': userId,
      'meal_type': mealType,
      'method': method,
      'timestamp': DateTime.now().toIso8601String(),
    });
    debugPrint("Saved to offline DB: $userId");
  }

  Future<int> getPendingCount() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('offline_attendance');
    return maps.length;
  }

  Future<String> syncData() async {
    final db = await database;
    final List<Map<String, dynamic>> pending = await db.query('offline_attendance');

    if (pending.isEmpty) return "No data to sync";

    final token = await _storage.read(key: 'jwt_token');
    int successCount = 0;

    for (var record in pending) {
      try {
        final response = await http.post(
          Uri.parse('${Config.baseUrl}/attendance/mark'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'user_id': record['user_id'],
            'meal_type': record['meal_type'],
            'method': record['method'],
          }),
        );

        if (response.statusCode == 200 || response.statusCode == 409) {
          // Success or Duplicate (consider synced)
          await db.delete('offline_attendance', where: 'id = ?', whereArgs: [record['id']]);
          successCount++;
        }
      } catch (e) {
        debugPrint("Sync failed for ${record['id']}: $e");
      }
    }

    return "Synced $successCount/${pending.length} records";
  }
}
