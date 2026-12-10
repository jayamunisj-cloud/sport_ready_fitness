import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:sqlite3/sqlite3.dart';

const _port = 8080;
const _planPath = '/plans';

Future<void> main() async {
  final database = sqlite3.open('sportready_demo.db');

  try {
    prepareDatabase(database);

    // Create fresh tokens for the two demo accounts
    final tokenA = createDemoToken();
    final tokenB = createDemoToken();
    final ownersByToken = {
      tokenA: 'demo-a',
      tokenB: 'demo-b',
    };

    // Bind the demo server to the local machine
    final server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      _port,
    );

    print('SportReady API running at http://127.0.0.1:$_port$_planPath');
    print('Demo Account A token: $tokenA');
    print('Demo Account B token: $tokenB');

    await for (final request in server) {
      await handleRequest(request, database, ownersByToken);
    }
  } finally {
    database.dispose();
  }
}

String createDemoToken() {
  final random = Random.secure();
  final bytes = List<int>.generate(32, (_) => random.nextInt(256));
  return base64UrlEncode(bytes);
}

void prepareDatabase(Database database) {
  database.execute('''
    CREATE TABLE IF NOT EXISTS training_plans (
      id INTEGER PRIMARY KEY,
      sport TEXT NOT NULL,
      practice_date TEXT NOT NULL,
      minutes_by_drill TEXT NOT NULL,
      owner_key TEXT
    )
  ''');

  // Add the owner column to older demo databases
  final columns = database.select('PRAGMA table_info(training_plans)');
  if (!columns.any((column) => column['name'] == 'owner_key')) {
    database.execute(
      'ALTER TABLE training_plans ADD COLUMN owner_key TEXT',
    );
  }

  database.execute('''
    CREATE INDEX IF NOT EXISTS idx_training_plans_owner_key
    ON training_plans(owner_key)
  ''');
}

Future<void> handleRequest(
    HttpRequest request,
    Database database,
    Map<String, String> ownersByToken,
    ) async {
  final response = request.response;

  try {
    final path = request.uri.pathSegments;
    if (path.isEmpty || path.first != 'plans' || path.length > 2) {
      sendError(response, HttpStatus.notFound, 'Route not found.');
      return;
    }

    // Identify the demo account from the bearer token
    final authorization =
    request.headers.value(HttpHeaders.authorizationHeader);
    final bearer = RegExp(r'^Bearer (\S+)$', caseSensitive: false)
        .firstMatch(authorization ?? '');
    final owner = ownersByToken[bearer?.group(1)];

    if (owner == null) {
      response.headers.set('WWW-Authenticate', 'Bearer');
      sendError(
        response,
        HttpStatus.unauthorized,
        'A valid demo token is required.',
      );
      return;
    }

    // Handle requests to the plans collection
    if (path.length == 1) {
      switch (request.method) {
        case 'GET':
        // Return only plans owned by the requesting account
          final rows = database.select(
            '''
            SELECT id, sport, practice_date, minutes_by_drill
            FROM training_plans
            WHERE owner_key = ?
            ORDER BY practice_date, id
            ''',
            [owner],
          );

          sendJson(response, HttpStatus.ok, [
            for (final row in rows)
              {
                'id': row['id'],
                'sport': row['sport'],
                'date': row['practice_date'],
                'minutesByDrill':
                jsonDecode(row['minutes_by_drill'] as String),
              },
          ]);
          return;

        case 'POST':
        // Validate the plan and save it under the requesting account
          final plan = await readPlan(request);
          database.execute(
            '''
            INSERT INTO training_plans
              (sport, practice_date, minutes_by_drill, owner_key)
            VALUES (?, ?, ?, ?)
            ''',
            [plan.sport, plan.date, jsonEncode(plan.minutesByDrill), owner],
          );

          final id =
          database.select('SELECT last_insert_rowid() AS id').single['id'];
          sendJson(response, HttpStatus.created, {
            'id': id,
            'sport': plan.sport,
            'date': plan.date,
            'minutesByDrill': plan.minutesByDrill,
          });
          return;

        default:
          sendMethodNotAllowed(response, 'GET, POST');
          return;
      }
    }

    final id = int.tryParse(path[1]);
    if (id == null || id <= 0) {
      throw const FormatException(
        'Use a positive whole number for the plan ID.',
      );
    }

    // Match both the plan ID and owner for updates and deletions
    String message;
    switch (request.method) {
      case 'PUT':
        final plan = await readPlan(request);
        database.execute(
          '''
          UPDATE training_plans
          SET sport = ?, practice_date = ?, minutes_by_drill = ?
          WHERE id = ? AND owner_key = ?
          ''',
          [plan.sport, plan.date, jsonEncode(plan.minutesByDrill), id, owner],
        );
        message = 'Training plan updated.';
        break;

      case 'DELETE':
        database.execute(
          'DELETE FROM training_plans WHERE id = ? AND owner_key = ?',
          [id, owner],
        );
        message = 'Training plan deleted.';
        break;

      default:
        sendMethodNotAllowed(response, 'PUT, DELETE');
        return;
    }

    // Return 404 if the operation did not affect a plan
    final changed = database.select('SELECT changes() AS count').single['count'];
    if (changed == 0) {
      sendError(response, HttpStatus.notFound, 'Training plan not found.');
      return;
    }

    sendJson(response, HttpStatus.ok, {'id': id, 'message': message});
  } on FormatException catch (error) {
    sendError(response, HttpStatus.badRequest, error.message);
  } catch (error) {
    stderr.writeln(error);
    sendError(
      response,
      HttpStatus.internalServerError,
      'Could not process the training plan request.',
    );
  } finally {
    await response.close();
  }
}

Future<({
String sport,
String date,
Map<String, int> minutesByDrill,
})> readPlan(HttpRequest request) async {
  // Read the request body as a JSON object
  final body = await utf8.decoder.bind(request).join();
  final data = jsonDecode(body);

  if (data is! Map<String, dynamic>) {
    throw const FormatException('Send a JSON object.');
  }

  final sport = data['sport'];
  final date = data['date'];
  final drills = data['minutesByDrill'];

  if (sport is! String || sport.trim().isEmpty) {
    throw const FormatException('Enter a sport.');
  }

  if (date is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) {
    throw const FormatException('Use YYYY-MM-DD for the practice date.');
  }

  // Reject dates that Dart normalises to a different calendar day
  final parsedDate = DateTime.tryParse(date);
  if (parsedDate == null ||
      parsedDate.toIso8601String().split('T').first != date) {
    throw const FormatException('Enter a valid practice date.');
  }

  if (drills is! Map<String, dynamic> || drills.isEmpty) {
    throw const FormatException('Add at least one drill.');
  }

  final minutesByDrill = <String, int>{};

  // Require unique drill names and positive whole-number durations
  for (final drill in drills.entries) {
    final name = drill.key.trim();
    final minutes = drill.value;

    if (name.isEmpty || minutes is! int || minutes <= 0) {
      throw const FormatException(
        'Each drill needs a name and a positive whole number of minutes.',
      );
    }
    if (minutesByDrill.containsKey(name)) {
      throw const FormatException('Each drill needs a unique name.');
    }
    minutesByDrill[name] = minutes;
  }

  return (sport: sport.trim(), date: date, minutesByDrill: minutesByDrill);
}

void sendJson(HttpResponse response, int statusCode, Object body) {
  response.statusCode = statusCode;
  response.headers.contentType = ContentType.json;
  response.write(jsonEncode(body));
}

void sendError(HttpResponse response, int statusCode, String message) {
  sendJson(response, statusCode, {'error': message});
}

void sendMethodNotAllowed(HttpResponse response, String allowedMethods) {
  response.headers.set('Allow', allowedMethods);
  sendError(
    response,
    HttpStatus.methodNotAllowed,
    'Allowed methods: $allowedMethods.',
  );
}