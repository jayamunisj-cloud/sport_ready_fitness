import 'package:flutter/material.dart';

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
  const TrainingHistoryScreen({super.key});

  @override
  State<TrainingHistoryScreen> createState() => _TrainingHistoryScreenState();
}

class _TrainingHistoryScreenState extends State<TrainingHistoryScreen> {
  final _repository = CompletedSessionRepository();
  bool _savingNote = false;

  Future<void> _addNote(CompletedSession session, String drillName) async {
    if (_savingNote) return;

    final note = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => InjuryJournalScreen(drillName: drillName),
      ),
    );

    if (!mounted || note == null || note.trim().isEmpty) return;

    setState(() => _savingNote = true);

    try {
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

  @override
  Widget build(BuildContext context) {
    final dates = MaterialLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Training History')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (completedSessions.isEmpty)
            const Text('No completed sessions yet.'),
          for (final session in completedSessions.reversed)
            Card(
              child: ListTile(
                title: Text(session.sport),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(dates.formatMediumDate(session.completedAt)),
                    for (final drill in session.secondsByDrill.entries)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('${drill.key} · ${drill.value} sec'),
                        subtitle: Text(
                          session.notesByDrill[drill.key] ?? 'Add injury note',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _savingNote
                            ? null
                            : () => _addNote(session, drill.key),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}