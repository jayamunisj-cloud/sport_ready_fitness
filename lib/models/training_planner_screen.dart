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
  static const _navy = Color(0xFF101D36);
  static const _blue = Color(0xFF1763D6);
  static const _darkBlue = Color(0xFF1046A2);
  static const _lightBlue = Color(0xFFEAF2FF);
  static const _border = Color(0xFFD6E3F3);
  static const _lightRed = Color(0xFFFFEEF0);
  static const _darkRed = Color(0xFFB42342);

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

  final _viewModel = TrainingPlannerViewModel();
  final _scrollController = ScrollController();
  final Map<String, String> _drillMinutes = {};

  String? _selectedSport;
  DateTime? _selectedDate;
  TrainingPlan? _editingPlan;
  int _formVersion = 0;
  bool _isWriting = false;

  List<String> get _currentDrills {
    final plan = _editingPlan;
    if (plan != null && plan.sport == _selectedSport) {
      return plan.minutesByDrill.keys.toList();
    }

    return _drillsBySport[_selectedSport] ?? const <String>[];
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<bool> _confirmPlanAction({
    required String title,
    required String message,
    bool deleting = false,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(
          title,
          style: const TextStyle(color: _darkBlue),
        ),
        content: Text(message),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: _darkBlue),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: deleting ? _darkRed : _blue,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('OK'),
          ),
        ],
      ),
    );

    return confirmed == true;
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
      builder: (dialogContext, child) {
        final theme = Theme.of(dialogContext);

        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: _blue,
              onPrimary: Colors.white,
            ),
            datePickerTheme: theme.datePickerTheme.copyWith(
              headerBackgroundColor: _lightBlue,
              headerForegroundColor: _darkBlue,
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              cancelButtonStyle: TextButton.styleFrom(
                foregroundColor: _darkBlue,
              ),
              confirmButtonStyle: TextButton.styleFrom(
                foregroundColor: _darkBlue,
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (!mounted || pickedDate == null) return;
    setState(() => _selectedDate = pickedDate);
  }

  Future<void> _savePlan() async {
    if (_isWriting) return;

    final editingPlan = _editingPlan;
    final sport = _selectedSport;
    final date = _selectedDate;
    final drillInputs = {
      for (final drill in _currentDrills) drill: _drillMinutes[drill] ?? '5',
    };

    FocusScope.of(context).unfocus();

    if (editingPlan != null) {
      final confirmed = await _confirmPlanAction(
        title: 'Update training plan?',
        message: 'Save your changes to this training plan?',
      );

      if (!mounted || !confirmed || _isWriting) return;
    }

    setState(() => _isWriting = true);

    final error = await _viewModel.savePlan(
      sport: sport,
      date: date,
      drillInputs: drillInputs,
      editingPlan: editingPlan,
    );

    if (!mounted) return;

    setState(() {
      _isWriting = false;
      if (error == null) {
        _editingPlan = null;
        _formVersion++;
      }
    });

    _showMessage(
      error ?? (editingPlan == null
          ? 'Training plan saved.'
          : 'Training plan updated.'),
    );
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

    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _deletePlan(TrainingPlan plan) async {
    if (_isWriting) return;

    final date = MaterialLocalizations.of(context).formatMediumDate(plan.date);
    final confirmed = await _confirmPlanAction(
      title: 'Delete training plan?',
      message: 'Remove the ${plan.sport} plan for $date? '
          'Completed sessions will stay in Training History.',
      deleting: true,
    );

    if (!mounted || !confirmed || _isWriting) return;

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

    _showMessage(error ?? 'Training plan deleted.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _openSession(TrainingPlan plan) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SessionTrackerScreen(plan: plan),
      ),
    );

    if (!mounted) return;
    setState(() {});
  }

  Widget _buildSavedPlanCard(TrainingPlan plan, String dateLabel) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                plan.sport,
                style: const TextStyle(
                  color: _darkBlue,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                dateLabel,
                style: const TextStyle(color: Color(0xFF475569)),
              ),
              trailing: const Icon(Icons.chevron_right, color: _blue),
              onTap: _isWriting ? null : () => _openSession(plan),
            ),
            const Divider(color: Color(0xFFE2E8F0)),
            for (final drill in plan.minutesByDrill.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        drill.key,
                        style: const TextStyle(color: _navy),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${drill.value} min',
                      style: const TextStyle(
                        color: _navy,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: _lightBlue,
                      foregroundColor: _darkBlue,
                      minimumSize: const Size(0, 48),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: _isWriting ? null : () => _editPlan(plan),
                    child: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: _lightRed,
                      foregroundColor: _darkRed,
                      minimumSize: const Size(0, 48),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: _isWriting ? null : () => _deletePlan(plan),
                    child: const Text('Delete'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final drills = _currentDrills;
    final date = _selectedDate;
    final dates = MaterialLocalizations.of(context);
    final plans = _viewModel.plans;
    final sports = {..._drillsBySport.keys, ?_selectedSport};

    final theme = Theme.of(context);

    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          primary: _blue,
          onPrimary: Colors.white,
        ),
      ),
      child: Scaffold(
        backgroundColor: _navy,
        appBar: AppBar(
          title: const Text('Training Planner'),
          backgroundColor: _navy,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/dashboard_sports.png',
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
            const ColoredBox(color: Color(0x66101D36)),
            SafeArea(
              top: false,
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xF5F4F8FD),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      const Text(
                        'Select a sport',
                        style: TextStyle(
                          color: _darkBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      DropdownButton<String>(
                        value: _selectedSport,
                        hint: const Text('Choose a sport'),
                        isExpanded: true,
                        dropdownColor: Colors.white,
                        items: [
                          for (final sport in sports)
                            DropdownMenuItem(value: sport, child: Text(sport)),
                        ],
                        onChanged: _isWriting
                            ? null
                            : (sport) {
                          if (sport == null || sport == _selectedSport) {
                            return;
                          }

                          setState(() {
                            _selectedSport = sport;
                            _drillMinutes.clear();
                            _formVersion++;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _darkBlue,
                          side: const BorderSide(color: _border),
                        ),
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
                        Text(
                          _editingPlan == null ? 'Sample drills' : 'Plan drills',
                          style: const TextStyle(
                            color: _darkBlue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        for (final drill in drills)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.check_circle_outline,
                              color: _blue,
                            ),
                            title: Text(drill),
                            trailing: SizedBox(
                              width: 80,
                              child: TextFormField(
                                key: ValueKey(
                                  '$_formVersion-$_selectedSport-$drill',
                                ),
                                enabled: !_isWriting,
                                initialValue: _drillMinutes[drill] ?? '5',
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Minutes',
                                ),
                                onChanged: (value) =>
                                _drillMinutes[drill] = value,
                              ),
                            ),
                          ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: _blue,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: _isWriting ? null : _savePlan,
                        child: Text(
                          _editingPlan == null ? 'Save Plan' : 'Update Plan',
                        ),
                      ),
                          if (plans.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            const Text(
                              'Saved plans',
                              style: TextStyle(
                                color: _darkBlue,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            for (final plan in plans)
                              _buildSavedPlanCard(
                                plan,
                                dates.formatMediumDate(plan.date),
                              ),
                          ],
                        ], // Column children
                      ), // Column
                    ), // Container
                  ), // ConstrainedBox
                ), // Center
              ), // SingleChildScrollView
            ), // SafeArea
          ], // Stack children
        ), // Stack
      ), // Scaffold
    ); // Theme
  } // build
} // _TrainingPlannerScreenState