import '../models/training_plan.dart';

class TrainingPlanRepository {
  List<TrainingPlan> get plans => List.unmodifiable(savedPlans);

  bool save(TrainingPlan plan, {TrainingPlan? editingPlan}) {
    if (editingPlan == null) {
      savedPlans.add(plan);
      return true;
    }

    final index = savedPlans.indexOf(editingPlan);
    if (index == -1) return false;

    savedPlans[index] = plan;
    if (finishedPlans.remove(editingPlan)) {
      finishedPlans.add(plan);
    }
    return true;
  }

  void delete(TrainingPlan plan) {
    savedPlans.remove(plan);
    finishedPlans.remove(plan);
  }
}