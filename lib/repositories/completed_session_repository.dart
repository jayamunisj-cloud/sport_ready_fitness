import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../models/training_account.dart';
import '../models/training_history_screen.dart';

class CompletedSessionRepository {
  static const _table = 'completed_sessions';
  static Future<Database>? _opening;

  Future<Database> _database() async {
    // Share the database connection across repository calls
    final opening = _opening ??= _open();

    try {
      return await opening;
    } catch (_) {
      // Allow another attempt if opening fails
      if (identical(_opening, opening)) _opening = null;
      rethrow;
    }
  }

  Future<Database> _open() async {
    final folder = await getDatabasesPath();

    return openDatabase(
      '$folder/sportready_sessions.db',
      version: 3,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE $_table (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            sport TEXT NOT NULL,
            completed_at TEXT NOT NULL,
            seconds_by_drill TEXT NOT NULL,
            account_id TEXT
          )
        ''');
        await _createNotesTable(database);
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        // Bring older databases up to the current schema
        if (oldVersion < 2) {
          await _createNotesTable(database);
        }

        if (oldVersion < 3) {
          await database.execute('''
            ALTER TABLE $_table ADD COLUMN account_id TEXT
          ''');
        }
      },
    );
  }

  Future<void> _createNotesTable(Database database) async {
    // Store one injury note per drill in each session
    await database.execute('''
      CREATE TABLE IF NOT EXISTS injury_notes (
        session_id INTEGER NOT NULL,
        drill_name TEXT NOT NULL,
        note TEXT NOT NULL,
        PRIMARY KEY (session_id, drill_name),
        FOREIGN KEY (session_id) REFERENCES $_table(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> loadSessions() async {
    final account = TrainingAccount.requireCurrent();
    final database = await _database();

    // Load sessions and notes for the active account
    final sessionRows = await database.query(
      _table,
      where: 'account_id = ?',
      whereArgs: [account.id],
      orderBy: 'id',
    );

    final noteRows = await database.rawQuery(
      '''
      SELECT n.session_id, n.drill_name, n.note
      FROM injury_notes AS n
      JOIN $_table AS s ON s.id = n.session_id
      WHERE s.account_id = ?
      ''',
      [account.id],
    );

    if (!account.isCurrent) return;

    // Group each session's notes by drill name
    final notesBySession = <int, Map<String, String>>{};
    for (final row in noteRows) {
      final sessionId = row['session_id'] as int;
      final notes = notesBySession.putIfAbsent(sessionId, () => {});
      notes[row['drill_name'] as String] = row['note'] as String;
    }

    final sessions = [
      for (final row in sessionRows)
        CompletedSession(
          row['sport'] as String,
          DateTime.parse(row['completed_at'] as String).toLocal(),
          Map<String, int>.from(
            jsonDecode(row['seconds_by_drill'] as String) as Map,
          ),
          id: row['id'] as int,
          notesByDrill: notesBySession[row['id'] as int],
        ),
    ];

    completedSessions
      ..clear()
      ..addAll(sessions);
  }

  Future<void> saveSession({
    required String sport,
    required DateTime completedAt,
    required Map<String, int> secondsByDrill,
  }) async {
    final account = TrainingAccount.requireCurrent();
    final drills = Map<String, int>.of(secondsByDrill);
    final database = await _database();

    if (!account.isCurrent) {
      throw StateError('The signed-in account changed.');
    }

    // Store the timestamp in UTC and the drill times as JSON
    final id = await database.insert(_table, {
      'sport': sport,
      'completed_at': completedAt.toUtc().toIso8601String(),
      'seconds_by_drill': jsonEncode(drills),
      'account_id': account.id,
    });

    if (!account.isCurrent) return;

    completedSessions.add(
      CompletedSession(sport, completedAt.toLocal(), drills, id: id),
    );
  }

  Future<void> saveNote(
      CompletedSession session,
      String drillName,
      String note,
      ) async {
    final account = TrainingAccount.requireCurrent();
    final sessionId = session.id;
    final text = note.trim();

    if (sessionId == null) {
      throw StateError('This session has no saved ID.');
    }

    if (!session.secondsByDrill.containsKey(drillName) || text.isEmpty) {
      throw ArgumentError('Choose a drill and enter a note.');
    }

    final database = await _database();

    // Check session ownership and save the note in one transaction
    await database.transaction((transaction) async {
      final ownedSessions = await transaction.query(
        _table,
        columns: ['id'],
        where: 'id = ? AND account_id = ?',
        whereArgs: [sessionId, account.id],
        limit: 1,
      );

      if (!account.isCurrent) {
        throw StateError('The signed-in account changed.');
      }

      if (ownedSessions.isEmpty) {
        throw StateError('This session is unavailable for this account.');
      }

      // Replace any existing note for the same session and drill
      await transaction.insert(
        'injury_notes',
        {
          'session_id': sessionId,
          'drill_name': drillName,
          'note': text,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });

    if (!account.isCurrent) return;
    session.notesByDrill[drillName] = text;
  }
}