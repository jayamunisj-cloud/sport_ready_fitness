import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/training_plan.dart';
import '../repositories/training_plan_repository.dart';

typedef ApiDemoPlan = ({int id, TrainingPlan plan});

class TrainingPlannerViewModel extends ChangeNotifier {
  static const _timeout = Duration(seconds: 5);
  static final _apiUri = Uri.parse('http://10.0.2.2:8080/plans');

  final _repository = TrainingPlanRepository();
  bool _disposed = false;

  List<TrainingPlan> get plans => _repository.plans;

  Future<List<ApiDemoPlan>> loadApiDemoPlans(String token) async {
    final data = await _requestDemoApi(
      method: 'GET',
      token: token,
      expectedStatus: HttpStatus.ok,
    );

    if (data is! List) {
      throw const FormatException('Expected a list of training plans.');
    }

    final plans = <ApiDemoPlan>[];

    for (final record in data) {
      if (record is! Map<String, dynamic>) {
        throw const FormatException('Expected a training plan object.');
      }

      final id = record['id'];
      final sport = record['sport'];
      final dateText = record['date'];
      final date = dateText is String ? DateTime.tryParse(dateText) : null;
      final drills = record['minutesByDrill'];

      if (id is! int ||
          id <= 0 ||
          sport is! String ||
          sport.trim().isEmpty ||
          date == null ||
          drills is! Map<String, dynamic> ||
          drills.isEmpty) {
        throw const FormatException('The API returned an invalid plan.');
      }

      final minutesByDrill = <String, int>{};

      for (final drill in drills.entries) {
        final minutes = drill.value;

        if (drill.key.trim().isEmpty || minutes is! int || minutes <= 0) {
          throw const FormatException('The API returned invalid drill minutes.');
        }

        minutesByDrill[drill.key] = minutes;
      }

      plans.add((
      id: id,
      plan: TrainingPlan(sport.trim(), date, minutesByDrill),
      ));
    }

    return plans;
  }

  Future<int> createApiDemoPlan({
    required String token,
    required String sport,
    required DateTime date,
    required Map<String, String> drillInputs,
  }) async {
    final plan = TrainingPlan(sport, date, _parseDrillMinutes(drillInputs));

    final data = await _requestDemoApi(
      method: 'POST',
      token: token,
      expectedStatus: HttpStatus.created,
      body: _planBody(plan),
    );

    final id = data is Map<String, dynamic> ? data['id'] : null;
    if (id is! int || id <= 0) {
      throw const FormatException('The API did not return a valid plan ID.');
    }

    return id;
  }

  Future<void> updateApiDemoPlan({
    required String token,
    required ApiDemoPlan record,
    required Map<String, String> drillInputs,
  }) async {
    final updatedPlan = TrainingPlan(
      record.plan.sport,
      record.plan.date,
      _parseDrillMinutes(drillInputs),
    );

    await _requestDemoApi(
      method: 'PUT',
      token: token,
      uri: _apiUri.replace(path: '${_apiUri.path}/${record.id}'),
      expectedStatus: HttpStatus.ok,
      body: _planBody(updatedPlan),
    );
  }

  Future<void> deleteApiDemoPlan({
    required String token,
    required int id,
  }) async {
    await _requestDemoApi(
      method: 'DELETE',
      token: token,
      uri: _apiUri.replace(path: '${_apiUri.path}/$id'),
      expectedStatus: HttpStatus.ok,
    );
  }

  Map<String, Object> _planBody(TrainingPlan plan) => {
    'sport': plan.sport,
    'date': plan.date.toIso8601String().split('T').first,
    'minutesByDrill': plan.minutesByDrill,
  };

  Future<Object?> _requestDemoApi({
    required String method,
    required String token,
    required int expectedStatus,
    Uri? uri,
    Map<String, Object>? body,
  }) async {
    final demoToken = token.trim();
    if (demoToken.isEmpty) {
      throw const FormatException('Enter a demo API token.');
    }

    final endpoint = uri ?? _apiUri;
    final client = HttpClient()..connectionTimeout = _timeout;

    try {
      final request = await client.openUrl(method, endpoint).timeout(_timeout);

      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $demoToken',
      );

      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.add(utf8.encode(jsonEncode(body)));
      }

      final response = await request.close().timeout(_timeout);

      if (response.statusCode == HttpStatus.unauthorized) {
        throw HttpException(
          'Token rejected. Use the token from the running demo server.',
          uri: endpoint,
        );
      }

      if (response.statusCode != expectedStatus) {
        throw HttpException(
          'The demo API returned HTTP ${response.statusCode}.',
          uri: endpoint,
        );
      }

      final text = await response
          .transform(utf8.decoder)
          .join()
          .timeout(_timeout);

      return jsonDecode(text);
    } finally {
      client.close(force: true);
    }
  }

  Map<String, int> _parseDrillMinutes(Map<String, String> drillInputs) {
    if (drillInputs.isEmpty) {
      throw const FormatException('Add at least one drill.');
    }

    final minutesByDrill = <String, int>{};

    for (final drill in drillInputs.entries) {
      final minutes = int.tryParse(drill.value.trim());

      if (minutes == null || minutes <= 0) {
        throw FormatException(
          'Enter a positive whole number for ${drill.key}.',
        );
      }

      minutesByDrill[drill.key] = minutes;
    }

    return minutesByDrill;
  }

  Future<String?> savePlan({
    required String? sport,
    required DateTime? date,
    required Map<String, String> drillInputs,
    TrainingPlan? editingPlan,
  }) async {
    if (sport == null || date == null) {
      return 'Choose a sport and practice date.';
    }

    final Map<String, int> minutesByDrill;
    try {
      minutesByDrill = _parseDrillMinutes(drillInputs);
    } on FormatException catch (error) {
      return error.message;
    }

    final plan = TrainingPlan(sport, date, minutesByDrill);

    try {
      final saved = await _repository.save(plan, editingPlan: editingPlan);
      if (!saved) return 'This plan is no longer available.';
    } catch (error) {
      debugPrint('Could not save training plan: $error');
      return 'Could not save the training plan. Please try again.';
    }

    if (!_disposed) notifyListeners();
    return null;
  }

  Future<String?> deletePlan(TrainingPlan plan) async {
    try {
      await _repository.delete(plan);
    } catch (error) {
      debugPrint('Could not delete training plan: $error');
      return 'Could not delete the training plan. Please try again.';
    }

    if (!_disposed) notifyListeners();
    return null;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}