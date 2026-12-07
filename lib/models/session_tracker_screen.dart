import 'dart:async';

import 'package:flutter/material.dart';

import '../repositories/completed_session_repository.dart';
import '../repositories/training_plan_repository.dart';
import 'training_history_screen.dart';
import 'training_plan.dart';

class SessionTrackerScreen extends StatefulWidget {
  final TrainingPlan plan;

  const SessionTrackerScreen({super.key, required this.plan});

  @override
  State<SessionTrackerScreen> createState() => _SessionTrackerScreenState();
}

class _SessionTrackerScreenState extends State<SessionTrackerScreen> {
  final _sessionRepository = CompletedSessionRepository();
  final _planRepository = TrainingPlanRepository();
  final _stopwatch = Stopwatch();
  final Map<String, int> _completedSeconds = {};

  String? _selectedDrill;
  Timer? _refreshTimer;
  bool _saving = false;
  bool _historySaved = false;

  @override
  void initState() {
    super.initState();

    final drills = widget.plan.minutesByDrill.keys;
    if (drills.isNotEmpty) {
      _selectedDrill = drills.first;
    }
  }

  void _selectDrill(String drill) {
    if (_selectedDrill == drill || _completedSeconds.containsKey(drill)) {
      return;
    }

    _refreshTimer?.cancel();
    setState(() {
      _selectedDrill = drill;
      _stopwatch
        ..stop()
        ..reset();
    });
  }

  void _startTimer() {
    if (_selectedDrill == null || _stopwatch.isRunning) return;

    setState(() => _stopwatch.start());

    _refreshTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _pauseTimer() {
    _refreshTimer?.cancel();
    setState(() => _stopwatch.stop());
  }

  void _resetTimer() {
    _refreshTimer?.cancel();
    setState(() {
      _stopwatch
        ..stop()
        ..reset();
    });
  }

  void _completeDrill() {
    final drill = _selectedDrill;
    final seconds = _stopwatch.elapsed.inSeconds;

    if (drill == null || seconds == 0) return;

    _refreshTimer?.cancel();
    setState(() {
      _completedSeconds[drill] = seconds;
      _stopwatch
        ..stop()
        ..reset();

      _selectedDrill = null;
      for (final nextDrill in widget.plan.minutesByDrill.keys) {
        if (!_completedSeconds.containsKey(nextDrill)) {
          _selectedDrill = nextDrill;
          break;
        }
      }
    });
  }

  Future<void> _saveSession() async {
    if (_saving || _selectedDrill != null || _completedSeconds.isEmpty) {
      return;
    }

    setState(() => _saving = true);

    final plan = widget.plan;

    try {
      // If marking the plan failed, retry only that step.
      if (!_historySaved) {
        await _sessionRepository.saveSession(
          sport: plan.sport,
          completedAt: DateTime.now(),
          secondsByDrill: _completedSeconds,
        );
        _historySaved = true;
      }

      await _planRepository.markFinished(plan);
    } catch (_) {
      if (!mounted) return;

      setState(() => _saving = false);
      final message = _historySaved
          ? 'The session is in History. Tap Save Session again to mark the plan complete.'
          : 'Could not save the session. Please try again.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      return;
    }

    if (!mounted) return;

    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (_) => const TrainingHistoryScreen(),
      ),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _stopwatch.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalSeconds = _stopwatch.elapsed.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    final allDrillsCompleted =
        _selectedDrill == null && _completedSeconds.isNotEmpty;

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
                _completedSeconds.containsKey(drill.key)
                    ? '${drill.value} min planned · '
                    '${_completedSeconds[drill.key]} sec completed'
                    : '${drill.value} min planned',
              ),
              selected: _selectedDrill == drill.key,
              onTap: _saving ? null : () => _selectDrill(drill.key),
            ),
          const SizedBox(height: 16),
          Text(
            _selectedDrill ??
                (allDrillsCompleted
                    ? 'All drills completed'
                    : 'Tap a drill to select it'),
          ),
          Text(
            '$minutes:$seconds',
            style: const TextStyle(fontSize: 32),
          ),
          Wrap(
            spacing: 8,
            children: [
              ElevatedButton(
                onPressed: _selectedDrill == null || _stopwatch.isRunning
                    ? null
                    : _startTimer,
                child: const Text('Start'),
              ),
              if (allDrillsCompleted)
                ElevatedButton(
                  onPressed: _saving ? null : _saveSession,
                  child: Text(_saving ? 'Saving…' : 'Save Session'),
                ),
              OutlinedButton(
                onPressed: _stopwatch.isRunning ? _pauseTimer : null,
                child: const Text('Pause'),
              ),
              OutlinedButton(
                onPressed: _selectedDrill == null ? null : _resetTimer,
                child: const Text('Reset'),
              ),
              ElevatedButton(
                onPressed: _selectedDrill != null && totalSeconds > 0
                    ? _completeDrill
                    : null,
                child: const Text('Complete Drill'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}