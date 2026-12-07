class TrainingPlan {
  final String sport;
  final DateTime date;
  final Map<String, int> minutesByDrill;

  TrainingPlan(this.sport, this.date, this.minutesByDrill);
}

final List<TrainingPlan> savedPlans = [];
final Set<TrainingPlan> finishedPlans = {};