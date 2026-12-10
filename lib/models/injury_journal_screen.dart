import 'package:flutter/material.dart';

import 'find_doctor_screen.dart';
import 'sports_page_layout.dart';

class InjuryJournalScreen extends StatefulWidget {
  final String drillName;

  const InjuryJournalScreen({super.key, required this.drillName});

  @override
  State<InjuryJournalScreen> createState() => _InjuryJournalScreenState();
}

class _InjuryJournalScreenState extends State<InjuryJournalScreen> {
  static const _navy = Color(0xFF101D36);
  static const _blue = Color(0xFF1763D6);
  static const _darkBlue = Color(0xFF1046A2);
  static const _lightBlue = Color(0xFFEAF2FF);
  static const _border = Color(0xFFD6E3F3);

  // Track the selected body areas and note text
  final Set<String> _selectedAreas = {};
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _saveNote() {
    final text = _noteController.text.trim();

    // Require a body area and a written note
    if (_selectedAreas.isEmpty || text.isEmpty) {
      final message = _selectedAreas.isEmpty
          ? 'Select at least one body area.'
          : 'Enter an injury note.';

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
      return;
    }

    FocusScope.of(context).unfocus();

    // Return the selected areas and note to Training History
    Navigator.of(context).pop<String>(
      '${_selectedAreas.join(', ')}: $text',
    );
  }

  void _openDoctorPage() {
    FocusScope.of(context).unfocus();

    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const FindDoctorScreen(),
      ),
    );
  }

  Widget _bodyMarker(String area, double left, double top) {
    final isSelected = _selectedAreas.contains(area);

    return Positioned(
      left: left,
      top: top,
      child: IconButton(
        tooltip: area,
        isSelected: isSelected,
        color: _blue,
        icon: const Icon(Icons.add_circle),
        selectedIcon: const Icon(Icons.check_circle),
        onPressed: () {
          // Tap again to remove a selected area
          setState(() {
            if (isSelected) {
              _selectedAreas.remove(area);
            } else {
              _selectedAreas.add(area);
            }
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SportsPageLayout(
      title: 'Injury Journal',
      imagePath: 'assets/images/Find_a_doctor.jpg',
      children: [
        Text(
          widget.drillName,
          style: const TextStyle(
            color: _darkBlue,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Tap a marker to select a body area.',
          style: TextStyle(color: _navy),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _lightBlue,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _border),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: 220,
                height: 220,
                child: Stack(
                  children: [
                    const Center(
                      child: Icon(
                        Icons.accessibility_new,
                        size: 200,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                    // Position markers over the shoulders and knees
                    _bodyMarker('Right shoulder', 58, 65),
                    _bodyMarker('Left shoulder', 114, 65),
                    _bodyMarker('Right knee', 59, 137),
                    _bodyMarker('Left knee', 113, 137),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_selectedAreas.isEmpty)
          const Text(
            'No body areas selected',
            style: TextStyle(color: Color(0xFF475569)),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              // Display selected areas as chips
              for (final area in _selectedAreas)
                Chip(
                  label: Text(area),
                  labelStyle: const TextStyle(color: _darkBlue),
                  backgroundColor: _lightBlue,
                  side: const BorderSide(color: _border),
                ),
            ],
          ),
        const SizedBox(height: 16),
        TextField(
          controller: _noteController,
          minLines: 3,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: 'Injury note',
            alignLabelWithHint: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: _blue,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: _saveNote,
          icon: const Icon(Icons.save_outlined),
          label: const Text('Save Note'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: _darkBlue,
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: _openDoctorPage,
          icon: const Icon(Icons.medical_services_outlined),
          label: const Text('Find a Doctor'),
        ),
      ],
    );
  }
}