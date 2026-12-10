import 'dart:async';

import 'package:flutter/material.dart';

import '../repositories/completed_session_repository.dart';
import '../repositories/training_plan_repository.dart';
import 'sports_page_layout.dart';
import 'training_history_screen.dart';
import 'training_plan.dart';

class SessionTrackerScreen extends StatefulWidget {
  final TrainingPlan plan;

  const SessionTrackerScreen({super.key, required this.plan});

  @override
  State<SessionTrackerScreen> createState() => _SessionTrackerScreenState();
}

class _SessionTrackerScreenState extends State<SessionTrackerScreen> {
  static const _navy = Color(0xFF101D36);
  static const _blue = Color(0xFF1763D6);
  static const _darkBlue = Color(0xFF1046A2);
  static const _lightBlue = Color(0xFFEAF2FF);
  static const _border = Color(0xFFD6E3F3);
  static const _muted = Color(0xFF475569);

  final _sessionRepository = CompletedSessionRepository();
  final _planRepository = TrainingPlanRepository();
  final _stopwatch = Stopwatch();
  final Map<String, int> _completedSeconds = {};

  String? _selectedDrill;
  Timer? _refreshTimer;
  bool _saving = false;
  bool _historySaved = false;

  DateTime get _practiceDate => DateUtils.dateOnly(widget.plan.date.toLocal());

  bool get _isBeforePracticeDate {
    final today = DateUtils.dateOnly(DateTime.now());
    return today.isBefore(_practiceDate);
  }

  @override
  void initState() {
    super.initState();

    // Select the first drill when the tracker opens
    final drills = widget.plan.minutesByDrill.keys;
    if (drills.isNotEmpty) {
      _selectedDrill = drills.first;
    }
  }

  void _selectDrill(String drill) {
    if (_saving ||
        _selectedDrill == drill ||
        _completedSeconds.containsKey(drill)) {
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
    if (_isBeforePracticeDate) {
      setState(() {});
      return;
    }

    if (_selectedDrill == null || _stopwatch.isRunning) return;

    // Start timing and refresh the display every second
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
    if (_isBeforePracticeDate) {
      setState(() {});
      return;
    }

    final drill = _selectedDrill;
    final seconds = _stopwatch.elapsed.inSeconds;
    if (drill == null || seconds == 0) return;

    _refreshTimer?.cancel();
    setState(() {
      // Store the elapsed time for this drill
      _completedSeconds[drill] = seconds;
      _stopwatch
        ..stop()
        ..reset();

      // Select the next unfinished drill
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

    if (_isBeforePracticeDate) {
      setState(() {});
      return;
    }

    setState(() => _saving = true);
    final plan = widget.plan;

    try {
      // Retry only the plan update
      if (!_historySaved) {
        await _sessionRepository.saveSession(
          sport: plan.sport,
          completedAt: DateTime.now(),
          secondsByDrill: _completedSeconds,
        );
        _historySaved = true;
      }

      // Mark the plan finished after saving the session
      await _planRepository.markFinished(plan);
    } catch (_) {
      if (!mounted) return;

      setState(() => _saving = false);
      final message = _historySaved
          ? 'The session is in History. Tap Save Session again to mark '
          'the plan complete.'
          : 'Could not save the session. Please try again.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      return;
    }

    if (!mounted) return;

    // Open Training History after saving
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

  Widget _buildDrillTile(String name, int plannedMinutes) {
    final recordedSeconds = _completedSeconds[name];
    final isSelected = _selectedDrill == name;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isSelected ? _lightBlue : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: isSelected ? _blue : _border),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          leading: Icon(
            recordedSeconds != null
                ? Icons.check_circle
                : isSelected
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
            color: recordedSeconds != null || isSelected ? _blue : _muted,
          ),
          title: Text(
            name,
            style: const TextStyle(color: _navy, fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            recordedSeconds == null
                ? '$plannedMinutes min planned'
                : '$plannedMinutes min planned · $recordedSeconds sec completed',
            style: const TextStyle(color: _muted),
          ),
          selected: isSelected,
          onTap: _saving || recordedSeconds != null
              ? null
              : () => _selectDrill(name),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sportTitle = Text(
      widget.plan.sport,
      style: const TextStyle(
        color: _darkBlue,
        fontSize: 22,
        fontWeight: FontWeight.bold,
      ),
    );

    if (_isBeforePracticeDate) {
      final dateLabel =
      MaterialLocalizations.of(context).formatFullDate(_practiceDate);

      return SportsPageLayout(
        title: 'Session Tracker',
        imagePath: 'assets/images/dashboard_sports.png',
        children: [
          sportTitle,
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _lightBlue,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.event_outlined, color: _blue),
                const SizedBox(height: 8),
                Text(
                  'Scheduled for $dateLabel',
                  style: const TextStyle(
                    color: _darkBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'You can start this practice on its scheduled date.',
                  style: TextStyle(color: _navy),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text('Go back'),
          ),
        ],
      );
    }

    final drills = widget.plan.minutesByDrill;
    final totalSeconds = _stopwatch.elapsed.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    final allDrillsCompleted =
        drills.isNotEmpty && _completedSeconds.length == drills.length;

    final outlinedStyle = OutlinedButton.styleFrom(
      foregroundColor: _darkBlue,
      minimumSize: const Size(0, 44),
    );

    return SportsPageLayout(
      title: 'Session Tracker',
      imagePath: 'assets/images/dashboard_sports.png',
      children: [
        sportTitle,
        const SizedBox(height: 4),
        Text(
          '${_completedSeconds.length} of ${drills.length} drills completed',
          style: const TextStyle(color: _muted),
        ),
        const SizedBox(height: 16),
        for (final drill in drills.entries)
          _buildDrillTile(drill.key, drill.value),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _lightBlue,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              const Icon(Icons.timer_outlined, color: _blue),
              const SizedBox(height: 8),
              Text(
                _selectedDrill ??
                    (allDrillsCompleted
                        ? 'All drills completed'
                        : 'No drills in this plan'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _darkBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (!allDrillsCompleted && drills.isNotEmpty)
                Text(
                  '$minutes:$seconds',
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
        ),
        if (_selectedDrill != null) ...[
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: _stopwatch.isRunning ? null : _startTimer,
                child: const Text('Start'),
              ),
              OutlinedButton(
                style: outlinedStyle,
                onPressed: _stopwatch.isRunning ? _pauseTimer : null,
                child: const Text('Pause'),
              ),
              OutlinedButton(
                style: outlinedStyle,
                onPressed: _resetTimer,
                child: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: totalSeconds > 0 ? _completeDrill : null,
            child: const Text('Complete Drill'),
          ),
        ],
        if (allDrillsCompleted) ...[
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _saveSession,
            child: Text(_saving ? 'Saving…' : 'Save Session'),
          ),
        ],
      ],
    );
  }
}
