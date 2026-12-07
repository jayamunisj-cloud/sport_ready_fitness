import 'package:flutter/material.dart';

class Doctor {
  final String id;
  final String name;
  final String specialty;
  final String clinic;
  final String city;

  const Doctor(this.id, this.name, this.specialty, this.clinic, this.city);
}

const doctors = [
  Doctor('DOC001', 'Dr. Amaya Fernando', 'Sports Medicine',
      'SportReady Demo Clinic A', 'Colombo'),
  Doctor('DOC002', 'Dr. Nuwan Perera', 'Orthopaedics',
      'SportReady Demo Clinic B', 'Kandy'),
  Doctor('DOC003', 'Dr. Kavindi Silva', 'Sports Medicine',
      'SportReady Demo Clinic C', 'Galle'),
  Doctor('DOC004', 'Dr. Ramesh Jayasinghe', 'Orthopaedics',
      'SportReady Demo Clinic A', 'Colombo'),
  Doctor('DOC005', 'Dr. Tharushi Dias', 'Rehabilitation Medicine',
      'SportReady Demo Clinic D', 'Negombo'),
  Doctor('DOC006', 'Dr. Nadeesha Perera', 'Sports Medicine',
      'SportReady Demo Clinic B', 'Kandy'),
  Doctor('DOC007', 'Dr. Kasun Silva', 'Orthopaedics',
      'SportReady Demo Clinic C', 'Galle'),
  Doctor('DOC008', 'Dr. Ishara Fernando', 'Rehabilitation Medicine',
      'SportReady Demo Clinic A', 'Colombo'),
  Doctor('DOC009', 'Dr. Dinuka Dias', 'Sports Medicine',
      'SportReady Demo Clinic D', 'Negombo'),
  Doctor('DOC010', 'Dr. Malini Jayasinghe', 'Orthopaedics',
      'SportReady Demo Clinic D', 'Negombo'),
];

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

  String selectedCity = 'All';
  String selectedSpecialty = 'All';

  Widget _buildFilter({
    required String label,
    required String value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) {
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
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _border),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: Colors.white,
          iconEnabledColor: _blue,
          style: const TextStyle(color: _navy, fontSize: 15),
          items: [
            for (final option in options)
              DropdownMenuItem<String>(
                value: option,
                child: Text(option, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onChanged,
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
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(
              backgroundColor: _lightBlue,
              foregroundColor: _blue,
              child: Icon(Icons.medical_services_outlined, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctor.name,
                    style: const TextStyle(
                      color: _darkBlue,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    doctor.specialty,
                    style: const TextStyle(
                      color: _navy,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    doctor.clinic,
                    style: const TextStyle(color: _muted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    doctor.city,
                    style: const TextStyle(color: _muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cities = ['All', ...doctors.map((doctor) => doctor.city).toSet()];
    final specialties = [
      'All',
      ...doctors.map((doctor) => doctor.specialty).toSet(),
    ];

    final matchingDoctors = doctors.where((doctor) {
      final matchesCity = selectedCity == 'All' || doctor.city == selectedCity;
      final matchesSpecialty =
          selectedSpecialty == 'All' || doctor.specialty == selectedSpecialty;
      return matchesCity && matchesSpecialty;
    }).toList();

    return Scaffold(
      backgroundColor: _navy,
      appBar: AppBar(
        title: const Text('Find a Doctor'),
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/Find_a_doctor.jpg',
            fit: BoxFit.cover,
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
                            value: selectedCity,
                            options: cities,
                            onChanged: (city) {
                              if (city == null) return;
                              setState(() => selectedCity = city);
                            },
                          ),
                          const SizedBox(height: 12),
                          _buildFilter(
                            label: 'Specialty',
                            value: selectedSpecialty,
                            options: specialties,
                            onChanged: (specialty) {
                              if (specialty == null) return;
                              setState(() => selectedSpecialty = specialty);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (matchingDoctors.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Text(
                          'No matching demo profiles. Try a different city or specialty.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _muted),
                        ),
                      ),
                    for (final doctor in matchingDoctors)
                      _buildDoctorCard(doctor),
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