import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import '../repositories/completed_session_repository.dart';
import 'injury_journal_screen.dart';

class CompletedSession {
  final int? id;
  final String sport;
  final DateTime completedAt;
  final Map<String, int> secondsByDrill;
  final Map<String, String> notesByDrill;

  CompletedSession(
      this.sport,
      this.completedAt,
      this.secondsByDrill, {
        this.id,
        Map<String, String>? notesByDrill,
      }) : notesByDrill = notesByDrill ?? {};
}

final List<CompletedSession> completedSessions = [];

class TrainingHistoryScreen extends StatefulWidget {
  const TrainingHistoryScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<TrainingHistoryScreen> createState() => _TrainingHistoryScreenState();
}

class _TrainingHistoryScreenState extends State<TrainingHistoryScreen> {
  static const _navy = Color(0xFF101D36);
  static const _blue = Color(0xFF1763D6);
  static const _darkBlue = Color(0xFF1046A2);
  static const _lightBlue = Color(0xFFEAF2FF);
  static const _border = Color(0xFFD6E3F3);
  static const _muted = Color(0xFF475569);

  final _repository = CompletedSessionRepository();

  DateTime? _selectedDate;
  bool _savingNote = false;

  Future<void> _pickHistoryDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    var firstDate = today;
    var lastDate = today;

    // Include existing session dates in the picker range
    for (final session in completedSessions) {
      final date = DateUtils.dateOnly(session.completedAt.toLocal());
      if (date.isBefore(firstDate)) firstDate = date;
      if (date.isAfter(lastDate)) lastDate = date;
    }

    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? today,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Filter training history',
      builder: (dialogContext, child) {
        final theme = Theme.of(dialogContext);

        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: _blue,
              onPrimary: Colors.white,
            ),
            datePickerTheme: theme.datePickerTheme.copyWith(
              backgroundColor: Colors.white,
              headerBackgroundColor: _lightBlue,
              headerForegroundColor: _darkBlue,
              surfaceTintColor: Colors.transparent,
            ),
          ),
          child: child!,
        );
      },
    );

    if (!mounted || selected == null) return;
    setState(() => _selectedDate = selected);
  }

  Future<void> _addNote(CompletedSession session, String drillName) async {
    if (_savingNote) return;

    setState(() => _savingNote = true);

    try {
      final note = await Navigator.of(context).push<String>(
        MaterialPageRoute<String>(
          builder: (_) => InjuryJournalScreen(drillName: drillName),
        ),
      );

      if (!mounted || note == null || note.trim().isEmpty) return;

      // Save the note against the selected session and drill
      await _repository.saveNote(session, drillName, note);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the injury note.')),
      );
    } finally {
      if (mounted) setState(() => _savingNote = false);
    }
  }

  Widget _buildSessionCard(CompletedSession session, String dateLabel) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: _lightBlue,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Colors.white,
                    foregroundColor: _blue,
                    child: Icon(Icons.calendar_today_outlined, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.sport,
                          style: const TextStyle(
                            color: _darkBlue,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          dateLabel,
                          style: const TextStyle(color: _muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Show the recorded time and note for each drill
          for (final drill in session.secondsByDrill.entries) ...[
            const Divider(height: 1, color: _border),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              title: Text(
                drill.key,
                style: const TextStyle(
                  color: _navy,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                session.notesByDrill[drill.key] ?? 'Add injury note',
                style: const TextStyle(color: _muted),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${drill.value} sec',
                    style: const TextStyle(
                      color: _darkBlue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right, color: _blue),
                ],
              ),
              onTap: _savingNote ? null : () => _addNote(session, drill.key),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dates = MaterialLocalizations.of(context);
    final contentTop = MediaQuery.paddingOf(context).top + kToolbarHeight;
    final selectedDate = _selectedDate;
    // Filter the session list by local date
    final visibleSessions = completedSessions.reversed.where(
          (session) =>
      selectedDate == null ||
          DateUtils.isSameDay(session.completedAt.toLocal(), selectedDate),
    ).toList();

    return Scaffold(
      backgroundColor: _navy,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: BackButton(
          onPressed: widget.onBack ?? () => Navigator.of(context).maybePop(),
        ),
        toolbarHeight: kToolbarHeight,
        title: const Text('Training History'),
        backgroundColor: const Color(0xA6101D36),
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/dashboard_sports.png',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            excludeFromSemantics: true,
          ),
          const ColoredBox(color: Color(0x66101D36)),
          SafeArea(
            top: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 512),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(16, contentTop + 16, 16, 16),
                  children: [
                    if (completedSessions.isNotEmpty)
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _blue,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 48),
                        ),
                        onPressed: _savingNote ? null : _pickHistoryDate,
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(
                          selectedDate == null
                              ? 'Filter by date'
                              : dates.formatFullDate(selectedDate),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    if (selectedDate != null) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: _lightBlue,
                          foregroundColor: _darkBlue,
                          minimumSize: const Size(0, 48),
                        ),
                        onPressed: _savingNote
                            ? null
                            : () => setState(() => _selectedDate = null),
                        child: const Text('Show all'),
                      ),
                    ],
                    if (completedSessions.isNotEmpty)
                      const SizedBox(height: 14),
                    // Show a message when there are no sessions to display
                    if (visibleSessions.isEmpty)
                      Card(
                        margin: EdgeInsets.zero,
                        color: Colors.white,
                        surfaceTintColor: Colors.transparent,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: const BorderSide(color: _border),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            selectedDate == null
                                ? 'No completed sessions yet.'
                                : 'No sessions were completed on this date.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: _muted),
                          ),
                        ),
                      ),
                    for (final session in visibleSessions)
                      _buildSessionCard(
                        session,
                        dates.formatFullDate(session.completedAt.toLocal()),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

