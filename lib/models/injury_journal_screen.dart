import 'package:flutter/material.dart';
import 'find_doctor_screen.dart';

class InjuryJournalScreen extends StatefulWidget {
  final String drillName;

  const InjuryJournalScreen({super.key, required this.drillName});

  @override
  State<InjuryJournalScreen> createState() => _InjuryJournalScreenState();
}

class _InjuryJournalScreenState extends State<InjuryJournalScreen> {
  final Set<String> selectedAreas = {};
  final noteController = TextEditingController();

  @override
  void dispose() {
    noteController.dispose();
    super.dispose();
  }

  void saveNote() {
    final text = noteController.text.trim();

    if (selectedAreas.isEmpty || text.isEmpty) {
      final message = selectedAreas.isEmpty
          ? 'Select at least one body area.'
          : 'Enter an injury note.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      return;
    }

    Navigator.pop(context, '${selectedAreas.join(', ')}: $text');
  }

  Widget bodyMarker(String area, double left, double top) {
    return Positioned(
      left: left,
      top: top,
      child: IconButton(
        tooltip: area,
        icon: Icon(
          selectedAreas.contains(area) ? Icons.check_circle : Icons.add_circle,
        ),
        color: Theme.of(context).colorScheme.primary,
        onPressed: () {
          setState(() {
            if (selectedAreas.contains(area)) {
              selectedAreas.remove(area);
            } else {
              selectedAreas.add(area);
            }
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Injury Journal')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(widget.drillName),
          const SizedBox(height: 12),
          const Text('Tap markers to select body areas'),
          Center(
            child: SizedBox(
              width: 220,
              height: 220,
              child: Stack(
                children: [
                  const Center(
                    child: Icon(
                      Icons.accessibility_new,
                      size: 200,
                      color: Colors.grey,
                    ),
                  ),
                  bodyMarker('Right shoulder', 58, 65),
                  bodyMarker('Left shoulder', 114, 65),
                  bodyMarker('Right knee', 59, 137),
                  bodyMarker('Left knee', 113, 137),
                ],
              ),
            ),
          ),
          Text(
            selectedAreas.isEmpty
                ? 'No body areas selected'
                : selectedAreas.join(', '),
          ),
          TextField(
            controller: noteController,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Injury note'),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: saveNote,
            child: const Text('Save Note'),
          ),
          OutlinedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const FindDoctorScreen(),
                ),
              );
            },
            child: const Text('Find a Doctor'),
          ),
        ],
      ),
    );
  }
}