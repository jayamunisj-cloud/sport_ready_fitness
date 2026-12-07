import 'package:flutter/foundation.dart';

import '../models/training_plan.dart';
import '../repositories/training_plan_repository.dart';

class TrainingPlannerViewModel extends ChangeNotifier {
  final _repository = TrainingPlanRepository();

  List<TrainingPlan> get plans => _repository.plans;

  String? savePlan({
    required String? sport,
    required DateTime? date,
    required Map<String, String> drillInputs,
    TrainingPlan? editingPlan,
  }) {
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

    if (!_repository.save(plan, editingPlan: editingPlan)) {
      return 'This plan is no longer available.';
    }

    notifyListeners();
    return null;
  }

  void deletePlan(TrainingPlan plan) {
    _repository.delete(plan);
    notifyListeners();
  }
}