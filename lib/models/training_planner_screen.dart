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
  final viewModel = TrainingPlannerViewModel();
  final Map<String, String> drillMinutes = {};

  String? selectedSport;
  DateTime? selectedDate;
  TrainingPlan? editingPlan;
  int formVersion = 0;

  final Map<String, List<String>> drillsBySport = {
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

  @override
  void dispose() {
    viewModel.dispose();
    super.dispose();
  }

  Future<void> pickPracticeDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final lastDate = DateTime(today.year + 1, today.month, today.day);

    var initialDate = selectedDate ?? today;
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

    setState(() {
      selectedDate = pickedDate;
    });
  }

  void savePlan() {
    final drills = drillsBySport[selectedSport] ?? <String>[];

    final error = viewModel.savePlan(
      sport: selectedSport,
      date: selectedDate,
      drillInputs: {
        for (final drill in drills) drill: drillMinutes[drill] ?? '5',
      },
      editingPlan: editingPlan,
    );

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    setState(() {
      editingPlan = null;
    });

    FocusScope.of(context).unfocus();
  }

  void editPlan(TrainingPlan plan) {
    setState(() {
      editingPlan = plan;
      selectedSport = plan.sport;
      selectedDate = plan.date;

      drillMinutes.clear();
      for (final drill in plan.minutesByDrill.entries) {
        drillMinutes[drill.key] = drill.value.toString();
      }

      formVersion++;
    });
  }

  void deletePlan(TrainingPlan plan) {
    viewModel.deletePlan(plan);

    setState(() {
      if (editingPlan == plan) {
        editingPlan = null;
      }
    });
  }

  Future<void> openSession(TrainingPlan plan) async {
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
    final drills = drillsBySport[selectedSport] ?? <String>[];
    final date = selectedDate;
    final dates = MaterialLocalizations.of(context);
    final plans = viewModel.plans;

    return Scaffold(
      appBar: AppBar(title: const Text('Training Planner')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select a sport'),
            DropdownButton<String>(
              value: selectedSport,
              hint: const Text('-Select-'),
              isExpanded: true,
              items: [
                for (final sport in drillsBySport.keys)
                  DropdownMenuItem(value: sport, child: Text(sport)),
              ],
              onChanged: (sport) {
                if (sport == null || sport == selectedSport) return;

                setState(() {
                  selectedSport = sport;
                  drillMinutes.clear();
                  formVersion++;
                });
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: pickPracticeDate,
              icon: const Icon(Icons.calendar_today),
              label: Text(
                date == null
                    ? 'Choose practice date'
                    : dates.formatMediumDate(date),
              ),
            ),
            if (drills.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Sample drills'),
              for (final drill in drills)
                ListTile(
                  leading: const Icon(Icons.check_circle_outline),
                  title: Text(drill),
                  trailing: SizedBox(
                    width: 80,
                    child: TextFormField(
                      key: ValueKey('$formVersion-$selectedSport-$drill'),
                      initialValue: drillMinutes[drill] ?? '5',
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Minutes'),
                      onChanged: (value) {
                        drillMinutes[drill] = value;
                      },
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: savePlan,
              child: Text(editingPlan == null ? 'Save Plan' : 'Update Plan'),
            ),
            if (plans.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Saved plans'),
              for (final plan in plans)
                ListTile(
                  title: Text(plan.sport),
                  onTap: () => openSession(plan),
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
                        onPressed: () => editPlan(plan),
                      ),
                      IconButton(
                        tooltip: 'Delete plan',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => deletePlan(plan),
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