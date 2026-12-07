import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../models/training_history_screen.dart';

class CompletedSessionRepository {
  static const _table = 'completed_sessions';
  static Future<Database>? _opening;

  Future<Database> _database() async {
    final opening = _opening ??= _open();

    try {
      return await opening;
    } catch (_) {
      if (identical(_opening, opening)) _opening = null;
      rethrow;
    }
  }

  Future<Database> _open() async {
    final folder = await getDatabasesPath();

    return openDatabase(
      '$folder/sportready_sessions.db',
      version: 2,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE $_table (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            sport TEXT NOT NULL,
            completed_at TEXT NOT NULL,
            seconds_by_drill TEXT NOT NULL
          )
        ''');
        await _createNotesTable(database);
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createNotesTable(database);
        }
      },
    );
  }

  Future<void> _createNotesTable(Database database) async {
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
    final database = await _database();
    final sessionRows = await database.query(_table, orderBy: 'id');
    final noteRows = await database.query('injury_notes');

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
    final database = await _database();
    final drills = Map<String, int>.of(secondsByDrill);

    final id = await database.insert(_table, {
      'sport': sport,
      'completed_at': completedAt.toUtc().toIso8601String(),
      'seconds_by_drill': jsonEncode(drills),
    });

    completedSessions.add(
      CompletedSession(sport, completedAt, drills, id: id),
    );
  }

  Future<void> saveNote(
      CompletedSession session,
      String drillName,
      String note,
      ) async {
    final sessionId = session.id;
    final text = note.trim();

    if (sessionId == null) {
      throw StateError('This session has no saved ID.');
    }
    if (!session.secondsByDrill.containsKey(drillName) || text.isEmpty) {
      throw ArgumentError('Choose a drill and enter a note.');
    }

    final database = await _database();

    await database.insert(
      'injury_notes',
      {
        'session_id': sessionId,
        'drill_name': drillName,
        'note': text,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    session.notesByDrill[drillName] = text;
  }
}