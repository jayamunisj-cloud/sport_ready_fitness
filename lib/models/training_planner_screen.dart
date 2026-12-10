import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../repositories/training_plan_repository.dart';
import '../view_models/training_planner_view_model.dart';
import 'session_tracker_screen.dart';
import 'training_plan.dart';

// Show API demo controls only when enabled in debug mode
const _showApiDemo = kDebugMode && bool.fromEnvironment('SHOW_API_DEMO');

const _navy = Color(0xFF101D36);
const _blue = Color(0xFF1763D6);
const _darkBlue = Color(0xFF1046A2);
const _lightBlue = Color(0xFFEAF2FF);
const _border = Color(0xFFD6E3F3);
const _lightRed = Color(0xFFFFEEF0);
const _darkRed = Color(0xFFB42342);

class TrainingPlannerScreen extends StatefulWidget {
  const TrainingPlannerScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<TrainingPlannerScreen> createState() => _TrainingPlannerScreenState();
}

class _TrainingPlannerScreenState extends State<TrainingPlannerScreen> {
  final _repository = TrainingPlanRepository();
  final _viewModel = TrainingPlannerViewModel();
  final _scrollController = ScrollController();
  final _drillInputs = <String, String>{};

  Map<String, Map<String, int>> _catalog = {};
  String? _selectedSport;
  DateTime? _selectedDate;
  TrainingPlan? _editingPlan;
  int _formVersion = 0;
  bool _loading = true;
  bool _loadFailed = false;
  bool _loadingApi = false;
  bool _writing = false;

  bool get _isVisible =>
      mounted && ModalRoute.of(context)?.isCurrent == true;

  // Use saved drill durations when editing the same sport
  Map<String, int> get _currentDrills {
    final plan = _editingPlan;
    if (plan != null && _selectedSport == plan.sport) {
      return plan.minutesByDrill;
    }

    return _catalog[_selectedSport] ?? const <String, int>{};
  }

  Map<String, String> get _currentDrillInputs => {
    for (final drill in _currentDrills.entries)
      drill.key: _drillInputs[drill.key] ?? drill.value.toString(),
  };

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  // Load the sports catalog and preset drills
  Future<void> _loadCatalog() async {
    try {
      final catalog = await _repository.loadSportsCatalog();
      if (!mounted) return;

      setState(() {
        _catalog = catalog;
        _loading = false;
        _loadFailed = false;

        final editingSport = _editingPlan?.sport;
        if (_selectedSport != editingSport) {
          if (!catalog.containsKey(_selectedSport)) {
            _selectedSport = editingSport;
            _drillInputs.clear();
          }

          _formVersion++;
        }
      });
    } catch (error) {
      debugPrint('Could not load sports: $error');
      if (!mounted) return;

      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _refreshCatalog() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });

    await _loadCatalog();
  }

  Future<void> _loadApiDemoPlans() async {
    if (_loadingApi || _writing) return;
    setState(() => _loadingApi = true);

    try {
      final token = await showDialog<String>(
        context: context,
        builder: (_) => const _ApiTokenDialog(actionLabel: 'Load'),
      );
      if (!_isVisible || token == null) return;

      final plans = await _viewModel.loadApiDemoPlans(token);
      if (!_isVisible) return;

      if (plans.isEmpty) {
        _showMessage('The API returned no demo plans.');
        return;
      }

      final dates = MaterialLocalizations.of(context);

      final selected = await showDialog<({ApiDemoPlan item, bool delete})>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          scrollable: true,
          title: Text(
            'API demo plans (${plans.length})',
            style: const TextStyle(color: _darkBlue),
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final item in plans) ...[
                if (item.id != plans.first.id) const Divider(height: 24),
                Text(
                  '${item.plan.sport} (#${item.id})',
                  style: const TextStyle(
                    color: _darkBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(dates.formatMediumDate(item.plan.date)),
                const SizedBox(height: 6),
                for (final drill in item.plan.minutesByDrill.entries)
                  Text('${drill.key}: ${drill.value} min'),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: _darkBlue),
                      onPressed: () => Navigator.of(dialogContext).pop(
                        (item: item, delete: false),
                      ),
                      child: const Text('Edit API plan'),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: _darkRed),
                      onPressed: () => Navigator.of(dialogContext).pop(
                        (item: item, delete: true),
                      ),
                      child: const Text('Delete API plan'),
                    ),
                  ],
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(foregroundColor: _darkBlue),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );

      if (!_isVisible || selected == null) return;

      if (selected.delete) {
        await _deleteApiDemoPlan(token, selected.item);
      } else {
        await _editApiDemoPlan(token, selected.item);
      }
    } catch (error) {
      debugPrint('Could not load API demo plans: $error');
      if (_isVisible) {
        _showMessage('Could not load API plans. Check the server and token.');
      }
    } finally {
      if (mounted) setState(() => _loadingApi = false);
    }
  }

  Future<void> _editApiDemoPlan(String token, ApiDemoPlan record) async {
    final drillInputs = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => _ApiPlanEditDialog(record: record),
    );
    if (!_isVisible || drillInputs == null) return;

    try {
      await _viewModel.updateApiDemoPlan(
        token: token,
        record: record,
        drillInputs: drillInputs,
      );

      if (_isVisible) _showMessage('API plan #${record.id} updated.');
    } on FormatException catch (error) {
      if (_isVisible) _showMessage(error.message);
    } catch (error) {
      debugPrint('Could not update the API demo plan: $error');
      if (_isVisible) {
        _showMessage(
          'Could not confirm the update. Reload API plans to check.',
        );
      }
    }
  }

  Future<void> _deleteApiDemoPlan(String token, ApiDemoPlan record) async {
    final confirmed = await _confirm(
      title: 'Delete API demo plan?',
      message: 'Delete ${record.plan.sport} (#${record.id}) from the demo server?',
      deleting: true,
    );
    if (!_isVisible || !confirmed) return;

    try {
      await _viewModel.deleteApiDemoPlan(token: token, id: record.id);

      if (_isVisible) _showMessage('API plan #${record.id} deleted.');
    } catch (error) {
      debugPrint('Could not delete the API demo plan: $error');
      if (_isVisible) {
        _showMessage('Could not confirm deletion. Reload API plans to check.');
      }
    }
  }

  Future<void> _saveApiDemoPlan() async {
    if (_loadingApi || _loading || _writing || _editingPlan != null) return;

    final sport = _selectedSport;
    final date = _selectedDate;
    if (sport == null || date == null) {
      _showMessage('Choose a sport and practice date.');
      return;
    }

    final drillInputs = _currentDrillInputs;
    FocusScope.of(context).unfocus();
    setState(() => _loadingApi = true);

    try {
      final token = await showDialog<String>(
        context: context,
        builder: (_) => const _ApiTokenDialog(actionLabel: 'Save'),
      );
      if (!_isVisible || token == null) return;

      final id = await _viewModel.createApiDemoPlan(
        token: token,
        sport: sport,
        date: date,
        drillInputs: drillInputs,
      );

      if (_isVisible) _showMessage('API demo plan saved. Plan ID: $id');
    } on FormatException catch (error) {
      if (_isVisible) _showMessage(error.message);
    } catch (error) {
      debugPrint('Could not save the API demo plan: $error');
      if (_isVisible) {
        _showMessage(
          'Could not confirm the API save. Reload API plans before retrying.',
        );
      }
    } finally {
      if (mounted) setState(() => _loadingApi = false);
    }
  }

  ThemeData _blueTheme(BuildContext context) {
    final theme = Theme.of(context);
    return theme.copyWith(
      colorScheme: theme.colorScheme.copyWith(
        primary: _blue,
        onPrimary: Colors.white,
      ),
    );
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    bool deleting = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(title, style: const TextStyle(color: _darkBlue)),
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
            child: Text(deleting ? 'Delete' : 'OK'),
          ),
        ],
      ),
    );

    return result == true;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  // Limit date selection to today or later
  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final lastDate = DateTime(today.year + 1, today.month, today.day);
    var initialDate = DateUtils.dateOnly(_selectedDate ?? today);

    if (initialDate.isBefore(today) || initialDate.isAfter(lastDate)) {
      initialDate = today;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: lastDate,
      //Date picker theme
      builder: (dialogContext, child) {
        final theme = _blueTheme(dialogContext);

        return Theme(
          data: theme.copyWith(
            datePickerTheme: theme.datePickerTheme.copyWith(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              headerBackgroundColor: _lightBlue,
              headerForegroundColor: _darkBlue,
            ),
          ),
          child: child!,
        );
      },
    );

    if (!mounted || picked == null) return;
    setState(() => _selectedDate = picked);
  }

  void _clearForm() {
    _editingPlan = null;
    _selectedSport = null;
    _selectedDate = null;
    _drillInputs.clear();
    _formVersion++;
  }

  // Reset drill inputs when the sport changes
  void _selectSport(String? sport) {
    if (sport == null || sport == _selectedSport) return;

    setState(() {
      _selectedSport = sport;
      _drillInputs.clear();
      _formVersion++;
    });
  }

  Future<void> _savePlan() async {
    if (_writing) return;

    final editingPlan = _editingPlan;
    final sport = _selectedSport;
    final date = _selectedDate;
    final drillInputs = _currentDrillInputs;

    FocusScope.of(context).unfocus();

    if (editingPlan != null) {
      final confirmed = await _confirm(
        title: 'Update training plan?',
        message: 'Save your changes to this training plan?',
      );
      if (!mounted || !confirmed || _writing) return;
    }

    setState(() => _writing = true);

    String? error;
    try {
      error = await _viewModel.savePlan(
        sport: sport,
        date: date,
        drillInputs: drillInputs,
        editingPlan: editingPlan,
      );
    } catch (_) {
      error = 'Could not save the training plan. Please try again.';
    }

    if (!mounted) return;

    setState(() {
      _writing = false;
      if (error == null) _clearForm();
    });

    _showMessage(
      error ??
          (editingPlan == null
              ? 'Training plan saved.'
              : 'Training plan updated.'),
    );
  }

  // Restore the saved plan details in the form
  void _editPlan(TrainingPlan plan) {
    setState(() {
      _editingPlan = plan;
      _selectedSport = plan.sport;
      _selectedDate = plan.date;
      _drillInputs.clear();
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

  // Confirm the deletion before removing the plan
  Future<void> _deletePlan(TrainingPlan plan) async {
    if (_writing) return;

    final date = MaterialLocalizations.of(context).formatMediumDate(plan.date);
    final confirmed = await _confirm(
      title: 'Delete training plan?',
      message: 'Remove the ${plan.sport} plan for $date? '
          'Completed sessions will stay in Training History.',
      deleting: true,
    );
    if (!mounted || !confirmed || _writing) return;

    setState(() => _writing = true);

    String? error;
    try {
      error = await _viewModel.deletePlan(plan);
    } catch (_) {
      error = 'Could not delete the training plan. Please try again.';
    }

    if (!mounted) return;

    setState(() {
      _writing = false;
      if (error == null && _editingPlan == plan) _clearForm();
    });

    _showMessage(error ?? 'Training plan deleted.');
  }

  bool _isFuturePlan(TrainingPlan plan) {
    return DateUtils.dateOnly(plan.date).isAfter(
      DateUtils.dateOnly(DateTime.now()),
    );
  }

  // Allow the tracker to open from the scheduled date
  Future<void> _openSession(TrainingPlan plan) async {
    if (_isFuturePlan(plan)) {
      final date = MaterialLocalizations.of(context).formatMediumDate(plan.date);
      _showMessage('You can start this session on $date.');
      return;
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SessionTrackerScreen(plan: plan),
      ),
    );

    if (mounted) setState(() {});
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
              subtitle: Text(dateLabel),
              trailing: Icon(
                _isFuturePlan(plan) ? Icons.lock_outline : Icons.chevron_right,
                color: _blue,
              ),
              onTap: _writing ? null : () => _openSession(plan),
            ),
            const Divider(color: _border),
            for (final drill in plan.minutesByDrill.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(child: Text(drill.key)),
                    const SizedBox(width: 12),
                    Text(
                      '${drill.value} min',
                      style: const TextStyle(fontWeight: FontWeight.w600),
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
                    onPressed: _writing ? null : () => _editPlan(plan),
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
                    onPressed: _writing ? null : () => _deletePlan(plan),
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

  Widget _buildForm(MaterialLocalizations dates) {
    final selectedSport = _selectedSport;
    final editingSport = _editingPlan?.sport;
    final date = _selectedDate;
    final drills = _currentDrills;
    final sports = <String>{
      ..._catalog.keys,
      if (editingSport != null) editingSport,
    };
    final canSave = !_writing && !_loading && drills.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_showApiDemo) ...[
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: _darkBlue),
            onPressed: _loadingApi || _writing ? null : _loadApiDemoPlans,
            icon: const Icon(Icons.cloud_download_outlined),
            label: const Text('Load API demo plans'),
          ),
          const SizedBox(height: 12),
        ],
        const Text(
          'Select a sport',
          style: TextStyle(color: _darkBlue, fontWeight: FontWeight.w600),
        ),
        DropdownButton<String>(
          value: selectedSport,
          hint: const Text('Choose a sport'),
          isExpanded: true,
          menuMaxHeight: 360,
          dropdownColor: Colors.white,
          items: [
            for (final sport in sports)
              DropdownMenuItem(value: sport, child: Text(sport)),
          ],
          onChanged: _writing || _loading || sports.isEmpty
              ? null
              : _selectSport,
        ),
        if (_loading)
          const LinearProgressIndicator()
        else if (_loadFailed)
          const Text('Could not load sports. Tap refresh to try again.')
        else if (_catalog.isEmpty)
            const Text('No sports with drills have been added yet.'),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: _darkBlue,
              side: const BorderSide(color: _border),
            ),
            onPressed: _writing ? null : _pickDate,
            icon: const Icon(Icons.calendar_today),
            label: Text(
              date == null
                  ? 'Choose practice date'
                  : dates.formatMediumDate(date),
            ),
          ),
        ),
        if (drills.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            _editingPlan == null ? 'Default drills' : 'Plan drills',
            style: const TextStyle(
              color: _darkBlue,
              fontWeight: FontWeight.w600,
            ),
          ),
          for (final drill in drills.entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.check_circle_outline, color: _blue),
              title: Text(drill.key),
              trailing: SizedBox(
                width: 80,
                child: TextFormField(
                  key: ValueKey('$_formVersion-$selectedSport-${drill.key}'),
                  enabled: !_writing,
                  initialValue: _drillInputs[drill.key] ?? drill.value.toString(),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Minutes'),
                  onChanged: (value) => _drillInputs[drill.key] = value,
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
          onPressed: canSave ? _savePlan : null,
          child: Text(_editingPlan == null ? 'Save Plan' : 'Update Plan'),
        ),
        if (_showApiDemo && _editingPlan == null)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: _darkBlue),
            onPressed: canSave && !_loadingApi ? _saveApiDemoPlan : null,
            icon: const Icon(Icons.cloud_upload_outlined),
            label: const Text('Save API demo plan'),
          ),
        if (_editingPlan != null)
          TextButton(
            onPressed: _writing ? null : () => setState(_clearForm),
            child: const Text('Cancel Edit'),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final dates = MaterialLocalizations.of(context);
    final plans = _viewModel.plans;
    final contentTop = MediaQuery.paddingOf(context).top + kToolbarHeight;

    return Theme(
      data: _blueTheme(context),
      child: Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: _navy,
        appBar: AppBar(
          toolbarHeight: kToolbarHeight,
          leading: BackButton(
            onPressed: widget.onBack ?? () => Navigator.of(context).maybePop(),
          ),
          title: const Text('Training Planner'),
          backgroundColor: const Color(0xA6101D36),
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
          ),
          actions: [
            IconButton(
              tooltip: 'Refresh sports',
              onPressed: _loading || _writing ? null : _refreshCatalog,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/dashboard_sports.png',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              excludeFromSemantics: true,
              errorBuilder: (context, error, stackTrace) =>
              const ColoredBox(color: _navy),
            ),
            const ColoredBox(color: Color(0x66101D36)),
            SafeArea(
              top: false,
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: EdgeInsets.fromLTRB(16, contentTop + 16, 16, 16),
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
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildForm(dates),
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
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ApiTokenDialog extends StatefulWidget {
  const _ApiTokenDialog({required this.actionLabel});

  final String actionLabel;

  @override
  State<_ApiTokenDialog> createState() => _ApiTokenDialogState();
}

class _ApiTokenDialogState extends State<_ApiTokenDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final token = _controller.text.trim();
    if (token.isNotEmpty) Navigator.of(context).pop(token);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      title: const Text(
        'Enter demo API token',
        style: TextStyle(color: _darkBlue),
      ),
      content: TextField(
        controller: _controller,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: const InputDecoration(labelText: 'Demo token'),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(foregroundColor: _darkBlue),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: _blue,
            foregroundColor: Colors.white,
          ),
          onPressed: _submit,
          child: Text(widget.actionLabel),
        ),
      ],
    );
  }
}

class _ApiPlanEditDialog extends StatefulWidget {
  const _ApiPlanEditDialog({required this.record});

  final ApiDemoPlan record;

  @override
  State<_ApiPlanEditDialog> createState() => _ApiPlanEditDialogState();
}

class _ApiPlanEditDialogState extends State<_ApiPlanEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, String> _inputs;

  @override
  void initState() {
    super.initState();
    _inputs = {
      for (final drill in widget.record.plan.minutesByDrill.entries)
        drill.key: drill.value.toString(),
    };
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;
    Navigator.of(context).pop(Map<String, String>.of(_inputs));
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;

    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      scrollable: true,
      title: Text(
        'Edit ${record.plan.sport} (#${record.id})',
        style: const TextStyle(color: _darkBlue),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final drill in record.plan.minutesByDrill.entries)
              TextFormField(
                initialValue: drill.value.toString(),
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: '${drill.key} (min)'),
                onChanged: (value) => _inputs[drill.key] = value,
                validator: (value) {
                  final minutes = int.tryParse(value?.trim() ?? '');
                  return minutes == null || minutes <= 0
                      ? 'Enter a positive whole number.'
                      : null;
                },
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(foregroundColor: _darkBlue),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: _blue,
            foregroundColor: Colors.white,
          ),
          onPressed: _submit,
          child: const Text('Update'),
        ),
      ],
    );
  }
}
