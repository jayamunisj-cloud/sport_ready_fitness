import 'package:flutter/foundation.dart';

import '../models/training_plan.dart';
import '../repositories/training_plan_repository.dart';

class TrainingPlannerViewModel extends ChangeNotifier {
  final _repository = TrainingPlanRepository();
  bool _disposed = false;

  List<TrainingPlan> get plans => _repository.plans;

  Future<String?> savePlan({
    required String? sport,
    required DateTime? date,
    required Map<String, String> drillInputs,
    TrainingPlan? editingPlan,
  }) async {
    if (sport == null || date == null) {
      return 'Choose a sport and practice date.';
    }

    if (drillInputs.isEmpty) {
      return 'Add at least one drill.';
    }

    final minutesByDrill = <String, int>{};

    for (final drill in drillInputs.entries) {
      final minutes = int.tryParse(drill.value.trim());

      if (minutes == null || minutes <= 0) {
        return 'Enter a positive whole number for ${drill.key}.';
      }

      minutesByDrill[drill.key] = minutes;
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