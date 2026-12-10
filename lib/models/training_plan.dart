// Represent a practice plan with a sport, date, and drill durations
class TrainingPlan {
  final String sport;
  final DateTime date;

  // Map each drill name to its planned duration in minutes
  final Map<String, int> minutesByDrill;

  TrainingPlan(this.sport, this.date, this.minutesByDrill);
}

// Keep saved training plans available in memory
final List<TrainingPlan> savedPlans = [];

// Track which training plans have been completed
final Set<TrainingPlan> finishedPlans = {};