import 'dart:async';
import 'package:flutter/material.dart';
import 'training_plan.dart';
import 'training_history_screen.dart';

class SessionTrackerScreen extends StatefulWidget {
  final TrainingPlan plan;

  const SessionTrackerScreen({super.key, required this.plan});

  @override
  State<SessionTrackerScreen> createState() => _SessionTrackerScreenState();
}

class _SessionTrackerScreenState extends State<SessionTrackerScreen> {
  String? selectedDrill;
  final stopwatch = Stopwatch();
  Timer? refreshTimer;
  final Map<String, int> completedSeconds = {};

  @override
  void initState() {
    super.initState();

    final drills = widget.plan.minutesByDrill.keys;
    if (drills.isNotEmpty) {
      selectedDrill = drills.first;
    }
  }

  void selectDrill(String drill) {
    if (selectedDrill == drill || completedSeconds.containsKey(drill)) return;

    refreshTimer?.cancel();
    setState(() {
      selectedDrill = drill;
      stopwatch.stop();
      stopwatch.reset();
    });
  }

  void startTimer() {
    setState(() {
      stopwatch.start();
    });

    refreshTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {});
    });
  }

  void pauseTimer() {
    refreshTimer?.cancel();
    setState(() {
      stopwatch.stop();
    });
  }

  void resetTimer() {
    refreshTimer?.cancel();
    setState(() {
      stopwatch.stop();
      stopwatch.reset();
    });
  }


  @override
  void dispose() {
    refreshTimer?.cancel();
    stopwatch.stop();
    super.dispose();
  }

  void completeDrill() {
    final drill = selectedDrill;
    final seconds = stopwatch.elapsed.inSeconds;

    if (drill == null || seconds == 0) return;

    refreshTimer?.cancel();

    setState(() {
      completedSeconds[drill] = seconds;
      stopwatch.stop();
      stopwatch.reset();

      selectedDrill = null;
      for (final nextDrill in widget.plan.minutesByDrill.keys) {
        if (!completedSeconds.containsKey(nextDrill)) {
          selectedDrill = nextDrill;
          break;
        }
      }
    });
  }
  void saveSession() {
    completedSessions.add(
      CompletedSession(
        widget.plan.sport,
        DateTime.now(),
        Map<String, int>.of(completedSeconds),
      ),
    );
    final plan = widget.plan;
    final today = DateTime.now();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);

    finishedPlans.add(plan);

    final alreadyPlanned = savedPlans.any(
          (saved) =>
      saved.sport == plan.sport &&
          DateUtils.isSameDay(saved.date, tomorrow) &&
          !finishedPlans.contains(saved),
    );

    if (!alreadyPlanned) {
      savedPlans.add(
        TrainingPlan(
          plan.sport,
          tomorrow,
          Map<String, int>.of(plan.minutesByDrill),
        ),
      );
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const TrainingHistoryScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalSeconds = stopwatch.elapsed.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(title: const Text('Session Tracker')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(widget.plan.sport),
          for (final drill in widget.plan.minutesByDrill.entries)
            ListTile(
              title: Text(drill.key),
              subtitle: Text(
                completedSeconds.containsKey(drill.key)
                    ? '${drill.value} min planned · ${completedSeconds[drill.key]} sec completed'
                    : '${drill.value} min planned',
              ),
              selected: selectedDrill == drill.key,
              onTap: () => selectDrill(drill.key),
            ),
          const SizedBox(height: 16),
          Text(
            selectedDrill ??
                (completedSeconds.isEmpty
                    ? 'Tap a drill to select it'
                    : 'All drills completed'),
          ),
          Text('$minutes:$seconds',
              style: const TextStyle(fontSize: 32)),
          Wrap(
            spacing: 8,
            children: [
              ElevatedButton(
                onPressed: selectedDrill == null || stopwatch.isRunning
                    ? null
                    : startTimer,
                child: const Text('Start'),
              ),
              if (completedSeconds.isNotEmpty && selectedDrill == null)
                ElevatedButton(
                  onPressed: saveSession,
                  child: const Text('Save Session'),
                ),
              OutlinedButton(
                onPressed: stopwatch.isRunning ? pauseTimer : null,
                child: const Text('Pause'),
              ),
              OutlinedButton(
                onPressed: selectedDrill == null ? null : resetTimer,
                child: const Text('Reset'),
              ),
              ElevatedButton(
                onPressed: totalSeconds > 0 ? completeDrill : null,
                child: const Text('Complete Drill'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}