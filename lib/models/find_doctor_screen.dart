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
  String selectedCity = 'All';
  String selectedSpecialty = 'All';

  @override
  Widget build(BuildContext context) {
    final cities = ['All', ...doctors.map((doctor) => doctor.city).toSet()];
    final specialties = [
      'All',
      ...doctors.map((doctor) => doctor.specialty).toSet(),
    ];

    final matchingDoctors = doctors.where((doctor) {
      final matchesCity =
          selectedCity == 'All' || doctor.city == selectedCity;
      final matchesSpecialty =
          selectedSpecialty == 'All' || doctor.specialty == selectedSpecialty;

      return matchesCity && matchesSpecialty;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Find a Doctor')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Fictional profiles for demonstration'),
          const SizedBox(height: 16),
          const Text('City'),
          DropdownButton<String>(
            value: selectedCity,
            isExpanded: true,
            items: [
              for (final city in cities)
                DropdownMenuItem(value: city, child: Text(city)),
            ],
            onChanged: (city) {
              if (city == null) return;
              setState(() {
                selectedCity = city;
              });
            },
          ),
          const Text('Specialty'),
          DropdownButton<String>(
            value: selectedSpecialty,
            isExpanded: true,
            items: [
              for (final specialty in specialties)
                DropdownMenuItem(value: specialty, child: Text(specialty)),
            ],
            onChanged: (specialty) {
              if (specialty == null) return;
              setState(() {
                selectedSpecialty = specialty;
              });
            },
          ),
          const SizedBox(height: 16),
          if (matchingDoctors.isEmpty)
            const Text('No matching demo profiles'),
          for (final doctor in matchingDoctors)
            Card(
              key: ValueKey(doctor.id),
              child: ListTile(
                title: Text(doctor.name),
                subtitle: Text(
                  '${doctor.specialty}\n${doctor.clinic}\n${doctor.city}',
                ),
              ),
            ),
        ],
      ),
    );
  }
}