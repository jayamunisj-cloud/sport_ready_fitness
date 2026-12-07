import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../models/training_account.dart';
import '../models/training_plan.dart';

class TrainingPlanRepository {
  static const _table = 'training_plans';
  static const _ownedPlan = 'id = ? AND account_id = ?';

  static final _planIds = Expando<int>('SQLite plan ID');
  static Future<Database>? _database;

  List<TrainingPlan> get plans {
    if (TrainingAccount.current == null) return const <TrainingPlan>[];
    return List<TrainingPlan>.unmodifiable(savedPlans);
  }

  Future<Database> _openDatabase() async {
    final directory = await getDatabasesPath();

    return openDatabase(
      '$directory/sportready_fitness.db',
      version: 3,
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
      },
      onUpgrade: (database, oldVersion, newVersion) async {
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
      },
    );
  }

  Future<Database> _getDatabase() async {
    final opening = _database ??= _openDatabase();

    try {
      return await opening;
    } catch (_) {
      if (identical(_database, opening)) _database = null;
      rethrow;
    }
  }

  Future<void> loadPlans() async {
    final account = TrainingAccount.requireCurrent();
    final database = await _getDatabase();

    final rows = await database.query(
      _table,
      where: 'account_id = ?',
      whereArgs: [account.id],
      orderBy: 'id',
    );

    if (!account.isCurrent) return;

    final loadedPlans = <TrainingPlan>[];
    final loadedFinishedPlans = <TrainingPlan>[];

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
    final database = await _getDatabase();

    if (!account.isCurrent) return false;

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

    final database = await _getDatabase();

    if (!account.isCurrent) {
      throw StateError('The signed-in account changed.');
    }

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

    final database = await _getDatabase();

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

    savedPlans.removeWhere((saved) => _planIds[saved] == id);
    finishedPlans.removeWhere((finished) => _planIds[finished] == id);
  }
}