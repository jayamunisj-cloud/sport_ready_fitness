import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../models/training_account.dart';
import '../models/training_plan.dart';
import 'package:flutter/services.dart' show rootBundle;

class TrainingPlanRepository {
  static const _databaseName = 'sportready_fitness.db';
  static const _databaseVersion = 4;
  static const _table = 'training_plans';
  static const _ownedPlan = 'id = ? AND account_id = ?';

  // Associate each in-memory plan with its SQLite row ID
  static final _planIds = Expando<int>('SQLite plan ID');
  static Future<Database>? _database;

  List<TrainingPlan> get plans {
    if (TrainingAccount.current == null) {
      return const <TrainingPlan>[];
    }
    return List<TrainingPlan>.unmodifiable(savedPlans);
  }

  static Future<Database> getDatabase() async {
    // Share one database opening operation across calls
    final opening = _database ??= _openDatabase();

    try {
      return await opening;
    } catch (_) {
      if (identical(_database, opening)) {
        _database = null;
      }
      rethrow;
    }
  }

  static Future<Database> _openDatabase() async {
    final directory = await getDatabasesPath();

    return openDatabase(
      '$directory/$_databaseName',
      version: _databaseVersion,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE $_table (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            sport TEXT NOT NULL,
            practice_date TEXT NOT NULL,
            minutes_by_drill TEXT NOT NULL,
            is_finished INTEGER NOT NULL DEFAULT 0,
            account_id TEXT
          )
        ''');

        // Load the bundled catalog when creating a new database
        await _createSportsCatalog(database);
        await database.execute(
          await rootBundle.loadString('assets/sql/sports.sql'),
        );
        await database.execute(
          await rootBundle.loadString('assets/sql/sport_drills.sql'),
        );
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        // Apply the schema changes needed by older databases
        if (oldVersion < 2) {
          await database.execute('''
            ALTER TABLE $_table
            ADD COLUMN is_finished INTEGER NOT NULL DEFAULT 0
          ''');
        }

        if (oldVersion < 3) {
          await database.execute('''
            ALTER TABLE $_table
            ADD COLUMN account_id TEXT
          ''');
        }

        if (oldVersion < 4) {
          await _createSportsCatalog(database);
        }
      },
    );
  }

  static Future<void> _createSportsCatalog(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS sports (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        display_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS sport_drills (
        id INTEGER PRIMARY KEY,
        sport_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        default_minutes INTEGER NOT NULL DEFAULT 5
          CHECK (default_minutes > 0),
        display_order INTEGER NOT NULL DEFAULT 0,
        UNIQUE (sport_id, name),
        FOREIGN KEY (sport_id) REFERENCES sports(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<Map<String, Map<String, int>>> loadSportsCatalog() async {
    final database = await getDatabase();
    final rows = await database.rawQuery('''
      SELECT s.name AS sport_name,
             d.name AS drill_name,
             d.default_minutes
      FROM sports AS s
      INNER JOIN sport_drills AS d ON d.sport_id = s.id
      ORDER BY s.display_order, s.name, d.display_order, d.id
    ''');

    // Group drills and their default durations by sport
    final catalog = <String, Map<String, int>>{};

    for (final row in rows) {
      final sport = row['sport_name'] as String;
      final drill = row['drill_name'] as String;
      final minutes = row['default_minutes'] as int;

      catalog.putIfAbsent(sport, () => <String, int>{})[drill] = minutes;
    }

    return catalog;
  }

  Future<void> loadPlans() async {
    final account = TrainingAccount.requireCurrent();
    final database = await getDatabase();

    // Retrieve plans belonging to the signed-in account
    final rows = await database.query(
      _table,
      where: 'account_id = ?',
      whereArgs: [account.id],
      orderBy: 'id',
    );

    if (!account.isCurrent) return;

    final loadedPlans = <TrainingPlan>[];
    final loadedFinishedPlans = <TrainingPlan>[];

    // Rebuild the plan objects and restore their completion state
    for (final row in rows) {
      final drills = jsonDecode(row['minutes_by_drill'] as String);
      final plan = TrainingPlan(
        row['sport'] as String,
        DateTime.parse(row['practice_date'] as String),
        Map<String, int>.from(drills as Map),
      );

      _planIds[plan] = row['id'] as int;
      loadedPlans.add(plan);

      if (row['is_finished'] == 1) {
        loadedFinishedPlans.add(plan);
      }
    }

    savedPlans
      ..clear()
      ..addAll(loadedPlans);

    finishedPlans
      ..clear()
      ..addAll(loadedFinishedPlans);
  }

  Future<bool> save(TrainingPlan plan, {TrainingPlan? editingPlan}) async {
    final account = TrainingAccount.requireCurrent();
    final database = await getDatabase();

    if (!account.isCurrent) return false;

    // Store the practice date as text and the drill durations as JSON
    final values = <String, Object?>{
      'sport': plan.sport,
      'practice_date': plan.date.toIso8601String(),
      'minutes_by_drill': jsonEncode(plan.minutesByDrill),
    };

    if (editingPlan == null) {
      final id = await database.insert(
        _table,
        {...values, 'account_id': account.id},
      );

      if (account.isCurrent) {
        _planIds[plan] = id;
        savedPlans.add(plan);
      }

      return true;
    }

    final id = _planIds[editingPlan];
    if (id == null || !savedPlans.contains(editingPlan)) return false;

    // Match both the plan ID and account ID when updating
    final updatedRows = await database.update(
      _table,
      values,
      where: _ownedPlan,
      whereArgs: [id, account.id],
    );

    if (updatedRows == 0) return false;
    if (!account.isCurrent) return true;

    final index = savedPlans.indexWhere((saved) => _planIds[saved] == id);
    if (index != -1) {
      final previousPlan = savedPlans[index];
      _planIds[plan] = id;
      savedPlans[index] = plan;

      // Carry the completion state over to the edited plan
      if (finishedPlans.remove(previousPlan)) {
        finishedPlans.add(plan);
      }
    }

    return true;
  }

  Future<void> markFinished(TrainingPlan plan) async {
    final account = TrainingAccount.requireCurrent();
    final id = _planIds[plan];

    if (id == null) {
      throw StateError('This training plan is no longer available.');
    }

    final database = await getDatabase();

    if (!account.isCurrent) {
      throw StateError('The signed-in account changed.');
    }

    // Persist the completion flag before updating the in-memory list
    final updatedRows = await database.update(
      _table,
      {'is_finished': 1},
      where: _ownedPlan,
      whereArgs: [id, account.id],
    );

    if (updatedRows == 0) {
      throw StateError('This training plan is no longer available.');
    }

    if (!account.isCurrent) return;

    final index = savedPlans.indexWhere((saved) => _planIds[saved] == id);
    if (index != -1) {
      final savedPlan = savedPlans[index];
      if (!finishedPlans.contains(savedPlan)) {
        finishedPlans.add(savedPlan);
      }
    }
  }

  Future<void> delete(TrainingPlan plan) async {
    final account = TrainingAccount.requireCurrent();
    final id = _planIds[plan];

    if (id == null || !savedPlans.contains(plan)) {
      throw StateError('This training plan is no longer available.');
    }

    final database = await getDatabase();

    if (!account.isCurrent) {
      throw StateError('The signed-in account changed.');
    }

    final deletedRows = await database.delete(
      _table,
      where: _ownedPlan,
      whereArgs: [id, account.id],
    );

    if (deletedRows == 0) {
      throw StateError('This training plan is no longer available.');
    }

    if (!account.isCurrent) return;

    // Remove the deleted plan from both in memory collections
    savedPlans.removeWhere((saved) => _planIds[saved] == id);
    finishedPlans.removeWhere((finished) => _planIds[finished] == id);
  }
}