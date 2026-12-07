import 'package:flutter/material.dart';
import 'injury_journal_screen.dart';

class CompletedSession {
  final String sport;
  final DateTime completedAt;
  final Map<String, int> secondsByDrill;
  final Map<String, String> notesByDrill = {};

  CompletedSession(this.sport, this.completedAt, this.secondsByDrill);
}

final List<CompletedSession> completedSessions = [];

class TrainingHistoryScreen extends StatefulWidget {
  const TrainingHistoryScreen({super.key});

  @override
  State<TrainingHistoryScreen> createState() => _TrainingHistoryScreenState();
}

class _TrainingHistoryScreenState extends State<TrainingHistoryScreen> {
  Future<void> addNote(CompletedSession session, String drillName) async {
    final note = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => InjuryJournalScreen(drillName: drillName),
      ),
    );

    if (!mounted || note == null) return;

    setState(() {
      session.notesByDrill[drillName] = note;
    });
  }

  @override
  Widget build(BuildContext context) {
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
                    Text(
                      MaterialLocalizations.of(context)
                          .formatMediumDate(session.completedAt),
                    ),
                    for (final drill in session.secondsByDrill.entries)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('${drill.key} · ${drill.value} sec'),
                        subtitle: Text(session.notesByDrill[drill.key] ?? 'Add injury note'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => addNote(session, drill.key),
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