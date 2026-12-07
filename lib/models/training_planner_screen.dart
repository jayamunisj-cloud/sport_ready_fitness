import 'package:flutter/material.dart';

import '../view_models/training_planner_view_model.dart';
import 'session_tracker_screen.dart';
import 'training_plan.dart';

class TrainingPlannerScreen extends StatefulWidget {
  const TrainingPlannerScreen({super.key});

  @override
  State<TrainingPlannerScreen> createState() => _TrainingPlannerScreenState();
}

class _TrainingPlannerScreenState extends State<TrainingPlannerScreen> {
  final _viewModel = TrainingPlannerViewModel();
  final Map<String, String> _drillMinutes = {};

  String? _selectedSport;
  DateTime? _selectedDate;
  TrainingPlan? _editingPlan;
  int _formVersion = 0;
  bool _isWriting = false;

  static const _drillsBySport = <String, List<String>>{
    'Football': ['Dribbling', 'Short passing', 'Shooting'],
    'Badminton': ['Footwork', 'Short serves', 'Rally practice'],
    'Cricket': ['Catching', 'Throwing', 'Batting practice'],
    'Basketball': ['Dribbling', 'Layups', 'Free throws'],
    'Volleyball': ['Serving', 'Passing', 'Setting'],
    'Tennis': ['Forehand', 'Backhand', 'Serving'],
    'Table Tennis': ['Forehand drive', 'Backhand push', 'Serving'],
    'Swimming': ['Kickboard practice', 'Freestyle', 'Backstroke'],
    'Running': ['Easy jog', 'Running strides', 'Cool-down walk'],
    'Cycling': ['Easy cycling', 'Pedalling practice', 'Cool-down ride'],
  };

  List<String> get _currentDrills {
    final plan = _editingPlan;
    if (plan != null && plan.sport == _selectedSport) {
      return plan.minutesByDrill.keys.toList();
    }
    return _drillsBySport[_selectedSport] ?? const <String>[];
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _pickPracticeDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final lastDate = DateTime(today.year + 1, today.month, today.day);
    var initialDate = _selectedDate ?? today;

    if (initialDate.isBefore(today) || initialDate.isAfter(lastDate)) {
      initialDate = today;
    }

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: lastDate,
    );

    if (!mounted || pickedDate == null) return;
    setState(() => _selectedDate = pickedDate);
  }

  Future<void> _savePlan() async {
    if (_isWriting) return;

    final drillInputs = {
      for (final drill in _currentDrills) drill: _drillMinutes[drill] ?? '5',
    };

    setState(() => _isWriting = true);

    final error = await _viewModel.savePlan(
      sport: _selectedSport,
      date: _selectedDate,
      drillInputs: drillInputs,
      editingPlan: _editingPlan,
    );

    if (!mounted) return;

    setState(() {
      _isWriting = false;
      if (error == null) {
        _editingPlan = null;
        _formVersion++;
      }
    });

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    FocusScope.of(context).unfocus();
  }

  void _editPlan(TrainingPlan plan) {
    setState(() {
      _editingPlan = plan;
      _selectedSport = plan.sport;
      _selectedDate = plan.date;
      _drillMinutes
        ..clear()
        ..addEntries(
          plan.minutesByDrill.entries.map(
                (drill) => MapEntry(drill.key, drill.value.toString()),
          ),
        );
      _formVersion++;
    });
  }

  Future<void> _deletePlan(TrainingPlan plan) async {
    if (_isWriting) return;

    setState(() => _isWriting = true);
    final error = await _viewModel.deletePlan(plan);

    if (!mounted) return;

    setState(() {
      _isWriting = false;
      if (error == null && _editingPlan == plan) {
        _editingPlan = null;
        _formVersion++;
      }
    });

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  Future<void> _openSession(TrainingPlan plan) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SessionTrackerScreen(plan: plan),
      ),
    );

    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final drills = _currentDrills;
    final date = _selectedDate;
    final dates = MaterialLocalizations.of(context);
    final plans = _viewModel.plans;
    final sports = {..._drillsBySport.keys, if (_selectedSport != null) _selectedSport!};

    return Scaffold(
      appBar: AppBar(title: const Text('Training Planner')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select a sport'),
            DropdownButton<String>(
              value: _selectedSport,
              hint: const Text('-Select-'),
              isExpanded: true,
              items: [
                for (final sport in sports)
                  DropdownMenuItem(value: sport, child: Text(sport)),
              ],
              onChanged: _isWriting
                  ? null
                  : (sport) {
                if (sport == null || sport == _selectedSport) return;

                setState(() {
                  _selectedSport = sport;
                  _drillMinutes.clear();
                  _formVersion++;
                });
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _isWriting ? null : _pickPracticeDate,
              icon: const Icon(Icons.calendar_today),
              label: Text(
                date == null
                    ? 'Choose practice date'
                    : dates.formatMediumDate(date),
              ),
            ),
            if (drills.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(_editingPlan == null ? 'Sample drills' : 'Plan drills'),
              for (final drill in drills)
                ListTile(
                  leading: const Icon(Icons.check_circle_outline),
                  title: Text(drill),
                  trailing: SizedBox(
                    width: 80,
                    child: TextFormField(
                      key: ValueKey('$_formVersion-$_selectedSport-$drill'),
                      enabled: !_isWriting,
                      initialValue: _drillMinutes[drill] ?? '5',
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Minutes'),
                      onChanged: (value) => _drillMinutes[drill] = value,
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isWriting ? null : _savePlan,
              child: Text(_editingPlan == null ? 'Save Plan' : 'Update Plan'),
            ),
            if (plans.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Saved plans'),
              for (final plan in plans)
                ListTile(
                  title: Text(plan.sport),
                  onTap: _isWriting ? null : () => _openSession(plan),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dates.formatMediumDate(plan.date)),
                      for (final drill in plan.minutesByDrill.entries)
                        Text('${drill.key} · ${drill.value} min'),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Edit plan',
                        icon: const Icon(Icons.edit),
                        onPressed: _isWriting ? null : () => _editPlan(plan),
                      ),
                      IconButton(
                        tooltip: 'Delete plan',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: _isWriting ? null : () => _deletePlan(plan),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}