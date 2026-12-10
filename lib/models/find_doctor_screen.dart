import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle, SystemUiOverlayStyle;
import 'package:sqflite/sqflite.dart';

class Doctor {
  final String id;
  final String name;
  final String specialty;
  final String clinic;
  final String city;

  const Doctor(this.id, this.name, this.specialty, this.clinic, this.city);
}

Future<List<Doctor>> _loadDoctors() async {
  final folder = await getDatabasesPath();

  final db = await openDatabase(
    '$folder/sportready_doctors.db',
    version: 2,
    onConfigure: (db) async {
      await db.execute('PRAGMA foreign_keys = ON');
    },
    // Create the directory tables on first use
    onCreate: (db, version) async {
      await db.execute('''
        CREATE TABLE clinics (
          id INTEGER PRIMARY KEY,
          name TEXT NOT NULL,
          city TEXT NOT NULL,
          UNIQUE (name, city)
        )
      ''');

      await db.execute('''
        CREATE TABLE doctors (
          id TEXT PRIMARY KEY NOT NULL,
          name TEXT NOT NULL,
          specialty TEXT NOT NULL,
          clinic_id INTEGER NOT NULL REFERENCES clinics(id)
        )
      ''');

      // Load the fictional clinic and doctor records
      final clinicsSql = await rootBundle.loadString('assets/sql/clinics.sql');
      final doctorsSql = await rootBundle.loadString('assets/sql/doctors.sql');

      await db.execute(clinicsSql);
      await db.execute(doctorsSql);
    },
  );

  // Join each doctor with their clinic details
  final rows = await db.rawQuery('''
    SELECT d.id, d.name, d.specialty, c.name AS clinic, c.city
    FROM doctors AS d
    JOIN clinics AS c ON c.id = d.clinic_id
    ORDER BY d.name COLLATE NOCASE, d.id
  ''');

  return [
    for (final row in rows)
      Doctor(
        row['id'] as String,
        row['name'] as String,
        row['specialty'] as String,
        row['clinic'] as String,
        row['city'] as String,
      ),
  ];
}

class FindDoctorScreen extends StatefulWidget {
  const FindDoctorScreen({super.key});

  @override
  State<FindDoctorScreen> createState() => _FindDoctorScreenState();
}

class _FindDoctorScreenState extends State<FindDoctorScreen> {
  static const _navy = Color(0xFF101D36);
  static const _blue = Color(0xFF1763D6);
  static const _darkBlue = Color(0xFF1046A2);
  static const _lightBlue = Color(0xFFEAF2FF);
  static const _border = Color(0xFFD6E3F3);
  static const _muted = Color(0xFF475569);

  late Future<List<Doctor>> _doctorList;
  String? _selectedCity;
  String? _selectedSpecialty;

  @override
  void initState() {
    super.initState();
    _doctorList = _loadDoctors();
  }

  // Reload the directory from SQLite
  void _reloadDoctors() {
    setState(() => _doctorList = _loadDoctors());
  }

  Widget _buildFilter({
    required String label,
    required String? value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _border),
    );

    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: _darkBlue,
          fontWeight: FontWeight.w600,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 6,
        ),
        border: border,
        enabledBorder: border,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value ?? '',
          isExpanded: true,
          dropdownColor: Colors.white,
          iconEnabledColor: _blue,
          style: const TextStyle(color: _navy, fontSize: 15),
          items: [
            const DropdownMenuItem<String>(value: '', child: Text('All')),
            for (final option in options)
              DropdownMenuItem<String>(
                value: option,
                child: Text(option, overflow: TextOverflow.ellipsis),
              ),
          ],
          // Treat All as no filter
          onChanged: (option) {
            if (option == null) return;
            onChanged(option.isEmpty ? null : option);
          },
        ),
      ),
    );
  }

  Widget _buildDoctorCard(Doctor doctor) {
    return Card(
      key: ValueKey(doctor.id),
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: _border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: const CircleAvatar(
          backgroundColor: _lightBlue,
          foregroundColor: _blue,
          child: Icon(Icons.medical_services_outlined, size: 20),
        ),
        title: Text(
          doctor.name,
          style: const TextStyle(
            color: _darkBlue,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          '${doctor.specialty}\n${doctor.clinic}\n${doctor.city}',
          style: const TextStyle(color: _muted),
        ),
      ),
    );
  }

  Widget _message(String text) {
    return Card(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted),
        ),
      ),
    );
  }

  Widget _buildDirectory(List<Doctor> doctors) {
    // Build unique filter options from the directory
    final cities = doctors.map((doctor) => doctor.city.trim()).toSet()
      ..remove('');
    final specialties = doctors
        .map((doctor) => doctor.specialty.trim())
        .toSet()
      ..remove('');

    final cityOptions = cities.toList()..sort();
    final specialtyOptions = specialties.toList()..sort();

    final city = cities.contains(_selectedCity) ? _selectedCity : null;
    final specialty =
    specialties.contains(_selectedSpecialty) ? _selectedSpecialty : null;

    // Keep profiles that match both active filters
    final matches = doctors.where((doctor) {
      return (city == null || doctor.city.trim() == city) &&
          (specialty == null || doctor.specialty.trim() == specialty);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _lightBlue,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Fictional profiles for demonstration',
                style: TextStyle(
                  color: _darkBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              _buildFilter(
                label: 'City',
                value: city,
                options: cityOptions,
                onChanged: (value) => setState(() => _selectedCity = value),
              ),
              const SizedBox(height: 12),
              _buildFilter(
                label: 'Specialty',
                value: specialty,
                options: specialtyOptions,
                onChanged: (value) =>
                    setState(() => _selectedSpecialty = value),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        //Displaying matching doctor profiles
        if (matches.isEmpty)
          _message(
            doctors.isEmpty
                ? 'No doctor records have been added yet.'
                : 'No matching doctors. Try a different city or specialty.',
          ),
        for (final doctor in matches) _buildDoctorCard(doctor),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final contentTop = MediaQuery.paddingOf(context).top + kToolbarHeight;

    return Scaffold(
      backgroundColor: _navy,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        toolbarHeight: kToolbarHeight,
        title: const Text('Find a Doctor'),
        backgroundColor: const Color(0xA6101D36),
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
        ),
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            onPressed: _reloadDoctors,
            tooltip: 'Refresh directory',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/Find_a_doctor.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            excludeFromSemantics: true,
            errorBuilder: (context, error, stackTrace) =>
            const ColoredBox(color: _navy),
          ),
          const ColoredBox(color: Color(0x66101D36)),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(top: contentTop),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 512),
                  // Show loading, error, or directory content
                  child: FutureBuilder<List<Doctor>>(
                    future: _doctorList,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        );
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: _message(
                            'Could not load the directory. '
                                'Tap Refresh to try again.',
                          ),
                        );
                      }

                      return _buildDirectory(
                        snapshot.data ?? const <Doctor>[],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
