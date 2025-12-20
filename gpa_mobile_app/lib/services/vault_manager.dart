import 'dart:async';
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:crypto/crypto.dart';

class VaultManager {
  static final VaultManager _instance = VaultManager._internal();
  factory VaultManager() => _instance;
  VaultManager._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final docs = await getApplicationDocumentsDirectory();
    final path = join(docs.path, 'vault.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT UNIQUE NOT NULL,
            password TEXT NOT NULL,
            email TEXT,
            full_name TEXT,
            program TEXT,
            duration INTEGER,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
          )
        ''');

        await db.execute('''
          CREATE TABLE semesters (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            academic_year INTEGER,
            semester_num INTEGER,
            total_cu INTEGER,
            gpa REAL,
            cgpa REAL,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
          )
        ''');

        await db.execute('''
          CREATE TABLE courses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            semester_id INTEGER NOT NULL,
            name TEXT,
            credit_units INTEGER,
            grade_letter TEXT
          )
        ''');
      },
    );
  }

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<int?> registerUser(String username, String password, {String? fullName, String? email, String? program, int? duration}) async {
    final db = await database;
    try {
      final hashed = _hashPassword(password);
      final id = await db.insert('users', {
        'username': username,
        'password': hashed,
        'full_name': fullName,
        'email': email,
        'program': program,
        'duration': duration
      });
      return id;
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> loginUser(String username, String password) async {
    final db = await database;
    final hashed = _hashPassword(password);
    final rows = await db.query('users', where: 'username = ? AND password = ?', whereArgs: [username, hashed]);
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<int> createGuestUser(String name) async {
    final db = await database;
    final hashed = _hashPassword('guest');
    final id = await db.insert('users', {
      'username': name,
      'password': hashed,
      'full_name': name,
    });
    return id;
  }

  Future<int> saveSemester(int userId, int academicYear, int semesterNum, int totalCu, double gpa, double cgpa, List<Map<String, dynamic>>? courses) async {
    final db = await database;
    final semId = await db.insert('semesters', {
      'user_id': userId,
      'academic_year': academicYear,
      'semester_num': semesterNum,
      'total_cu': totalCu,
      'gpa': gpa,
      'cgpa': cgpa,
    });
    if (courses != null) {
      for (final c in courses) {
        await db.insert('courses', {
          'semester_id': semId,
          'name': c['name'],
          'credit_units': c['credit_units'],
          'grade_letter': c['grade_letter'],
        });
      }
    }
    return semId;
  }

  Future<List<Map<String, dynamic>>> getSemestersForUser(int userId) async {
    final db = await database;
    final rows = await db.query('semesters', where: 'user_id = ?', whereArgs: [userId], orderBy: 'academic_year, semester_num');
    return rows;
  }

  Future<List<Map<String, dynamic>>> getCoursesForSemester(int semesterId) async {
    final db = await database;
    final rows = await db.query('courses', where: 'semester_id = ?', whereArgs: [semesterId]);
    return rows;
  }

  Future<int> deleteSemester(int semesterId) async {
    final db = await database;
    // delete related courses first
    await db.delete('courses', where: 'semester_id = ?', whereArgs: [semesterId]);
    return await db.delete('semesters', where: 'id = ?', whereArgs: [semesterId]);
  }

  Future<int> updateSemester(int semesterId, {int? totalCu, double? gpa, double? cgpa}) async {
    final db = await database;
    final Map<String, Object?> values = {};
    if (totalCu != null) values['total_cu'] = totalCu;
    if (gpa != null) values['gpa'] = gpa;
    if (cgpa != null) values['cgpa'] = cgpa;
    if (values.isEmpty) return 0;
    return await db.update('semesters', values, where: 'id = ?', whereArgs: [semesterId]);
  }

  Future<void> replaceCoursesForSemester(int semesterId, List<Map<String, dynamic>> courses) async {
    final db = await database;
    // delete existing
    await db.delete('courses', where: 'semester_id = ?', whereArgs: [semesterId]);
    // insert new
    for (final c in courses) {
      await db.insert('courses', {
        'semester_id': semesterId,
        'name': c['name'],
        'credit_units': c['credit_units'],
        'grade_letter': c['grade_letter'],
      });
    }
  }
}
