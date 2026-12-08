INSERT OR IGNORE INTO doctors (id, name, specialty, clinic_id)
WITH demo_doctors (id, name, specialty, city) AS (
  VALUES
    ('DOC001', 'Dr. Demo Fernando', 'Sports Medicine', 'Colombo'),
    ('DOC002', 'Dr. Demo Perera', 'Orthopaedics', 'Colombo'),
    ('DOC003', 'Dr. Demo Silva', 'Rehabilitation Medicine', 'Colombo'),
    ('DOC004', 'Dr. Demo Jayasinghe', 'Sports Medicine', 'Colombo'),
    ('DOC005', 'Dr. Yashoda Dias', 'Sports Medicine', 'Kandy'),
    ('DOC006', 'Dr. Pathum Wijesinghe', 'Orthopaedics', 'Kandy'),
    ('DOC007', 'Dr. Eshan Ratnayake', 'Rehabilitation Medicine', 'Kandy'),
    ('DOC008', 'Dr. Abhishek Gunasekara', 'Sports Medicine', 'Kandy'),
    ('DOC009', 'Dr. Demo Abeywickrama', 'Sports Medicine', 'Galle'),
    ('DOC010', 'Dr. Demo Samarasinghe', 'Orthopaedics', 'Galle'),
    ('DOC011', 'Dr. Demo Wickramasinghe', 'Rehabilitation Medicine', 'Galle'),
    ('DOC012', 'Dr. Demo Sivarajah', 'Sports Medicine', 'Jaffna'),
    ('DOC013', 'Dr. Demo Tharmalingam', 'Orthopaedics', 'Jaffna'),
    ('DOC014', 'Dr. Demo Kanagasabai', 'Rehabilitation Medicine', 'Jaffna'),
    ('DOC015', 'Dr. Demo Rodrigo', 'Sports Medicine', 'Negombo'),
    ('DOC016', 'Dr. Demo Mendis', 'Orthopaedics', 'Negombo'),
    ('DOC017', 'Dr. Demo De Mel', 'Rehabilitation Medicine', 'Negombo'),
    ('DOC018', 'Dr. Demo Herath', 'Sports Medicine', 'Kurunegala'),
    ('DOC019', 'Dr. Demo Ekanayake', 'Orthopaedics', 'Kurunegala'),
    ('DOC020', 'Dr. Demo Dissanayake', 'Rehabilitation Medicine', 'Kurunegala'),
    ('DOC021', 'Dr. Demo Bandara', 'Sports Medicine', 'Anuradhapura'),
    ('DOC022', 'Dr. Demo Tennakoon', 'Orthopaedics', 'Anuradhapura'),
    ('DOC023', 'Dr. Demo Karunaratne', 'Rehabilitation Medicine', 'Anuradhapura'),
    ('DOC024', 'Dr. Demo Lakmal', 'Sports Medicine', 'Matara'),
    ('DOC025', 'Dr. Demo Pathirana', 'Orthopaedics', 'Matara'),
    ('DOC026', 'Dr. Demo Weerasinghe', 'Rehabilitation Medicine', 'Matara'),
    ('DOC027', 'Dr. Demo Rajendran', 'Sports Medicine', 'Batticaloa'),
    ('DOC028', 'Dr. Demo Nadarajah', 'Orthopaedics', 'Batticaloa'),
    ('DOC029', 'Dr. Demo Selvarajah', 'Rehabilitation Medicine', 'Batticaloa'),
    ('DOC030', 'Dr. Demo Fareed', 'Sports Medicine', 'Batticaloa')
)
SELECT d.id, d.name, d.specialty, c.id
FROM demo_doctors AS d
JOIN clinics AS c
  ON c.name = 'SportReady Demo Clinic' AND c.city = d.city;