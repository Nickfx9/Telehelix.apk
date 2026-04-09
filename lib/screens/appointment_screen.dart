import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// --- DATA MODEL (Synced with ConsultDoctor architecture) ---
class LocalDoctor {
  final String id;
  final String name;
  final String specialty;
  final String photoUrl;
  final String bio;
  final double rating;
  final dynamic fee;

  const LocalDoctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.photoUrl,
    required this.bio,
    required this.rating,
    required this.fee,
  });
}

class AppointmentScreen extends StatefulWidget {
  const AppointmentScreen({super.key});

  @override
  State<AppointmentScreen> createState() => _AppointmentScreenState();
}

class _AppointmentScreenState extends State<AppointmentScreen> {
  int _step = 0;
  final String backendUrl =
      "https://telehelix-backend-471218709027.us-central1.run.app";

  String? _selectedSpecialty;
  LocalDoctor? _selectedDoctor;
  DateTime _selectedDate = DateTime.now();
  String? _selectedTime;
  String? _selectedMode;

  final TextEditingController _symptomsController = TextEditingController();

  List<String> _availableSlots = [];
  bool _isLoading = false;

  final List<String> specialties = [
    "General Practitioner",
    "Pediatrics",
    "Dermatologist",
    "Mental Health",
    "Dentistry",
    "Cardiology",
  ];

  final Map<String, IconData> specialtyIcons = {
    "General Practitioner": Icons.local_hospital,
    "Pediatrics": Icons.child_care,
    "Dermatologist": Icons.healing,
    "Mental Health": Icons.psychology,
    "Dentistry": Icons.medical_services,
    "Cardiology": Icons.favorite,
  };

  final List<String> modes = ["Video Call", "Voice Call", "In-person"];

  @override
  void dispose() {
    _symptomsController.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _nextStep() => setState(() {
    if (_step < 4) _step++;
  });
  void _prevStep() => setState(() {
    if (_step > 0) _step--;
  });

  Future<void> _fetchAvailableSlots() async {
    if (_selectedDoctor == null) return;
    setState(() {
      _isLoading = true;
      _availableSlots = [];
      _selectedTime = null;
    });

    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final url = Uri.parse(
      "$backendUrl/api/appointments/slots?doctorId=${_selectedDoctor!.id}&date=$dateStr",
    );

    try {
      final user = FirebaseAuth.instance.currentUser;
      final token = await user?.getIdToken();
      final response = await http.get(
        url,
        headers: {"Authorization": "Bearer $token"},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _availableSlots = List<String>.from(
            data['slots'].map((s) => s['start']),
          );
        });
      }
    } catch (e) {
      _showSnack("Error fetching slots: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmBooking() async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      final token = await user?.getIdToken();
      final url = Uri.parse("$backendUrl/api/appointments/create");

      final String formattedDate =
          "${DateFormat('yyyy-MM-dd').format(_selectedDate)}T$_selectedTime:00";

      final dayName = DateFormat('EEEE').format(_selectedDate).toLowerCase();
      final timeId = _selectedTime!.replaceAll(':', '_');
      final slotId = "${dayName}_$timeId";

      // --- ADDED IDENTITY FIELDS TO JSON PAYLOAD ---
      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({
          "doctorId": _selectedDoctor!.id,
          "doctorName": _selectedDoctor!.name,
          "doctorImage": _selectedDoctor!.photoUrl,
          "patientName": user?.displayName ?? "User",
          "specialty": _selectedSpecialty,
          "mode": _selectedMode,
          "symptoms": _symptomsController.text.isEmpty
              ? "N/A"
              : _symptomsController.text,
          "appointmentDate": formattedDate,
          "date": DateFormat('yyyy-MM-dd').format(_selectedDate),
          "startTime": _selectedTime,
          "endTime": _selectedTime,
          "slotId": slotId,
        }),
      );

      if (response.statusCode == 201) {
        _showSnack("Appointment Confirmed Successfully!");
        if (mounted) Navigator.pop(context);
      } else {
        _showSnack("Booking failed. Please try again.");
      }
    } catch (e) {
      _showSnack("Booking Error: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _doctorCard(LocalDoctor d, bool isSelected) {
    return Card(
      elevation: isSelected ? 4 : 1,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected ? Colors.greenAccent : Colors.transparent,
          width: 2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                radius: 30,
                backgroundColor: Colors.grey[200],
                backgroundImage: d.photoUrl.isNotEmpty
                    ? NetworkImage(d.photoUrl)
                    : null,
                child: d.photoUrl.isEmpty
                    ? Text(
                        d.name[0],
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      )
                    : null,
              ),
              title: Text(
                d.name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              subtitle: Text('${d.specialty} • ${d.rating} ★'),
              trailing: Text(
                'KES ${d.fee}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                  fontSize: 15,
                ),
              ),
            ),
            const Divider(),
            const Text(
              "About Doctor:",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              d.bio,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: Colors.black87),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateRibbon() {
    return SizedBox(
      height: 90,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: 14,
        itemBuilder: (context, i) {
          final date = DateTime.now().add(Duration(days: i));
          final isSelected =
              DateFormat('yyyy-MM-dd').format(date) ==
              DateFormat('yyyy-MM-dd').format(_selectedDate);

          return GestureDetector(
            onTap: () {
              setState(() => _selectedDate = date);
              _fetchAvailableSlots();
            },
            child: Container(
              width: 70,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: isSelected ? Colors.greenAccent : Colors.white12,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat('EEE').format(date),
                    style: const TextStyle(color: Colors.white70),
                  ),
                  Text(
                    date.day.toString(),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSpecialtyStep() {
    return GridView.count(
      crossAxisCount: 2,
      children: specialties
          .map(
            (s) => GestureDetector(
              onTap: () {
                setState(() => _selectedSpecialty = s);
                _nextStep();
              },
              child: Card(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(specialtyIcons[s], size: 40, color: Colors.blue),
                    Text(s),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildDoctorStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Select a Specialist in $_selectedSpecialty",
          style: const TextStyle(color: Colors.white70, fontSize: 14),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('doctors')
                .where('specialization', isEqualTo: _selectedSpecialty)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Text(
                    "No doctors found.",
                    style: TextStyle(color: Colors.white),
                  ),
                );
              }

              return ListView.builder(
                itemCount: snapshot.data!.docs.length,
                itemBuilder: (context, i) {
                  var docData =
                      snapshot.data!.docs[i].data() as Map<String, dynamic>;
                  var docId = snapshot.data!.docs[i].id;

                  final doctor = LocalDoctor(
                    id: docId,
                    name: docData['fullName'] ?? 'Dr. Specialist',
                    specialty: docData['specialization'] ?? _selectedSpecialty!,
                    photoUrl: docData['profileImage'] ?? docData['image'] ?? '',
                    bio: docData['bio'] ?? 'Dedicated healthcare professional.',
                    rating: (docData['rating'] ?? 5.0).toDouble(),
                    fee: docData['consultationFee'] ?? docData['fee'] ?? 1000,
                  );

                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedDoctor = doctor);
                      _fetchAvailableSlots();
                      _nextStep();
                    },
                    child: _doctorCard(doctor, _selectedDoctor?.id == docId),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDateTimeStep() {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDateRibbon(),
            const SizedBox(height: 24),
            const Text(
              "Reason for Visit (Optional)",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _symptomsController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: "Describe your symptoms or reason for booking...",
                hintStyle: const TextStyle(color: Colors.white54),
                filled: true,
                fillColor: Colors.white.withOpacity(0.1),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 24),
            if (_isLoading)
              const Center(
                child: CircularProgressIndicator(color: Colors.white),
              )
            else if (_availableSlots.isNotEmpty) ...[
              const Text(
                "Available Time Slots",
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _availableSlots.map((time) {
                  final isSelected = _selectedTime == time;
                  return ChoiceChip(
                    label: Text(time),
                    selected: isSelected,
                    selectedColor: Colors.greenAccent,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.black : Colors.white,
                    ),
                    backgroundColor: Colors.white10,
                    onSelected: (val) =>
                        setState(() => _selectedTime = val ? time : null),
                  );
                }).toList(),
              ),
            ] else ...[
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    "No Slots Found",
                    style: TextStyle(color: Colors.orangeAccent),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _selectedTime != null ? _nextStep : null,
                child: const Text("Continue"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeStep() {
    return Column(
      children: modes
          .map(
            (m) => Card(
              child: ListTile(
                leading: Icon(
                  m.contains("Video")
                      ? Icons.videocam
                      : m.contains("Voice")
                      ? Icons.call
                      : Icons.person,
                ),
                title: Text(m),
                onTap: () {
                  setState(() => _selectedMode = m);
                  _nextStep();
                },
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildConfirmationStep() {
    return Column(
      children: [
        if (_selectedDoctor != null) _doctorCard(_selectedDoctor!, true),
        const SizedBox(height: 20),
        ListTile(
          title: const Text(
            "Appointment Details",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            "Date: ${DateFormat('MMM dd, yyyy').format(_selectedDate)}\nTime: $_selectedTime\nMode: $_selectedMode",
            style: const TextStyle(color: Colors.white70, height: 1.5),
          ),
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _confirmBooking,
            child: Text(_isLoading ? "Confirming..." : "Confirm & Book"),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Book Appointment")),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1976D2), Color(0xFF6A1B9A)],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              LinearProgressIndicator(value: (_step + 1) / 5),
              const SizedBox(height: 20),
              Expanded(child: _buildContent()),
              if (_step > 0 && _step < 4)
                TextButton(
                  onPressed: _prevStep,
                  child: const Text(
                    "Back",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_step == 0) return _buildSpecialtyStep();
    if (_step == 1) return _buildDoctorStep();
    if (_step == 2) return _buildDateTimeStep();
    if (_step == 3) return _buildModeStep();
    return _buildConfirmationStep();
  }
}
