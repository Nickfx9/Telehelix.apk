import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:afya_connect/screens/video_call_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

enum ConsultationMode { video, audio, chat }

class LocalDoctor {
  final String id;
  final String name;
  final String specialty;
  final String photoUrl;
  final String bio;
  final double rating;
  final bool availableNow;
  final dynamic fee; // Changed to dynamic to handle both int and string from DB

  const LocalDoctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.photoUrl,
    required this.bio,
    required this.rating,
    required this.availableNow,
    required this.fee,
  });
}

class ConsultDoctorScreen extends StatefulWidget {
  const ConsultDoctorScreen({super.key});

  @override
  State<ConsultDoctorScreen> createState() => _ConsultDoctorScreenState();
}

class _ConsultDoctorScreenState extends State<ConsultDoctorScreen> {
  int _step = 0;
  final List<String> _stepTitles = [
    'Specialty',
    'Mode',
    'Symptoms',
    'Doctor',
    'Confirm',
  ];

  final List<String> specialties = const [
    'General Practitioner',
    'Dermatologist',
    'Pediatrician',
    'Psychologist',
    'Obstetrics/Gynecology',
    'Cardiology',
    'Other',
  ];

  String? _selectedSpecialty;
  bool _isOtherSelected = false;
  final TextEditingController _customSpecialtyController =
      TextEditingController();
  final TextEditingController _symptomsController = TextEditingController();

  ConsultationMode? _selectedMode;
  bool _isMatching = false;
  LocalDoctor? _matchedDoctor;

  final Color _primaryBlue = const Color(0xFF1976D2);
  final Color _accentGreen = const Color(0xFF43A047);
  final String backendUrl =
      "https://telehelix-backend-471218709027.us-central1.run.app";

  @override
  void dispose() {
    _symptomsController.dispose();
    _customSpecialtyController.dispose();
    super.dispose();
  }

  String get _finalSpecialty {
    if (_isOtherSelected) {
      return _customSpecialtyController.text.trim();
    }
    return _selectedSpecialty ?? "";
  }

  Future<void> _initiateLiveConsultation() async {
    setState(() => _isMatching = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null)
        throw Exception("User session expired. Please log in again.");

      final idToken = await user.getIdToken();

      // ✅ HARDENED PAYLOAD: Sending patient name for the Doctor's Alert UI
      final response = await http.post(
        Uri.parse("$backendUrl/api/consultations/create"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $idToken",
        },
        body: jsonEncode({
          "doctorId": _matchedDoctor!.id,
          "mode": _selectedMode?.name,
          "symptoms": _symptomsController.text.trim(),
          "specialty": _finalSpecialty,
          "patientName": user.displayName ?? "Patient",
        }),
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final String sessionId = data['sessionId'];

        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => WaitingRoomScreen(
                sessionId: sessionId,
                doctor: _matchedDoctor!,
                mode: _selectedMode!,
              ),
            ),
          );
        }
      } else {
        // Parse backend error message if available
        final errorResponse = jsonDecode(response.body);
        throw Exception(
          errorResponse['message'] ?? "Doctor is currently unavailable.",
        );
      }
    } catch (e) {
      _showSnack("Request Failed: ${e.toString()}");
    } finally {
      if (mounted) setState(() => _isMatching = false);
    }
  }

  void _nextStep() {
    if (_step == 0) {
      if (_selectedSpecialty == null) {
        _showSnack('Please choose a specialty');
        return;
      }
      if (_isOtherSelected && _customSpecialtyController.text.isEmpty) {
        _showSnack('Please type your required specialty');
        return;
      }
    }
    if (_step == 1 && _selectedMode == null) {
      _showSnack('Please choose a consultation mode');
      return;
    }
    if (_step == 3 && _matchedDoctor == null) {
      _showSnack('Please select a doctor to continue');
      return;
    }

    if (_step < 4) {
      setState(() => _step += 1);
    } else if (_step == 4) {
      // Final confirmation step triggers the API call
      _initiateLiveConsultation();
    }
  }

  void _prevStep() {
    if (_step == 0) return;
    setState(() => _step -= 1);
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: msg.contains("Error") || msg.contains("failed")
            ? Colors.redAccent
            : null,
      ),
    );
  }

  Widget _buildStepHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8),
      child: Row(
        children: List.generate(_stepTitles.length, (i) {
          final active = i == _step;
          return Expanded(
            child: Column(
              children: [
                CircleAvatar(
                  radius: active ? 16 : 14,
                  backgroundColor: active ? _primaryBlue : Colors.grey[300],
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      color: active ? Colors.white : Colors.black87,
                      fontSize: active ? 14 : 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _stepTitles[i],
                  style: TextStyle(
                    fontSize: 11,
                    color: active ? _primaryBlue : Colors.black54,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildChooseSpecialty() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Choose a Specialty',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: specialties.map((s) {
            final selected = s == _selectedSpecialty;
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedSpecialty = s;
                  _isOtherSelected = (s == 'Other');
                });
              },
              child: Container(
                width: (MediaQuery.of(context).size.width - 64) / 3,
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 8,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? _primaryBlue.withOpacity(0.12)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected ? _primaryBlue : Colors.grey.shade300,
                    width: selected ? 1.6 : 1.0,
                  ),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: selected
                          ? _primaryBlue
                          : Colors.grey.shade200,
                      child: Icon(
                        _iconForSpecialty(s),
                        color: selected ? Colors.white : Colors.black54,
                        size: 18,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        if (_isOtherSelected) ...[
          const SizedBox(height: 20),
          const Text(
            'Type Specialty',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _customSpecialtyController,
            decoration: InputDecoration(
              hintText: 'e.g. Dentist, Optician...',
              filled: true,
              fillColor: Colors.grey[100],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildChooseMode() {
    Widget modeButton(
      ConsultationMode m,
      String label,
      IconData icon,
      Color color,
    ) {
      final selected = _selectedMode == m;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _selectedMode = m),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: selected ? color.withOpacity(0.15) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? color : Colors.grey.shade300,
                width: selected ? 1.6 : 1.0,
              ),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: selected ? color : Colors.grey.shade200,
                  child: Icon(
                    icon,
                    color: selected ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Consultation Mode',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            modeButton(
              ConsultationMode.video,
              'Video',
              Icons.videocam,
              _primaryBlue,
            ),
            const SizedBox(width: 10),
            modeButton(
              ConsultationMode.audio,
              'Voice',
              Icons.call,
              _accentGreen,
            ),
            const SizedBox(width: 10),
            modeButton(
              ConsultationMode.chat,
              'Chat',
              Icons.chat,
              Colors.purple,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSymptomsInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Describe your Symptoms',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _symptomsController,
          maxLines: 5,
          decoration: InputDecoration(
            hintText: 'e.g. Cough and fever for 2 days...',
            filled: true,
            fillColor: Colors.grey[100],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLiveDoctorSearch() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Available Specialists: $_finalSpecialty',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot>(
          // 🛡️ SECURITY: We still pull doctors marked as isOnline
          stream: FirebaseFirestore.instance
              .collection('doctors')
              .where('specialization', isEqualTo: _finalSpecialty)
              .where('isOnline', isEqualTo: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return _buildNoDoctorsFound();
            }

            // 🕒 TRUTH FILTER: Filter out "Ghost" doctors locally
            final activeDoctors = snapshot.data!.docs.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              if (data['lastPresence'] == null) return false;

              Timestamp lastPulse = data['lastPresence'];
              int secondsSincePulse = DateTime.now()
                  .difference(lastPulse.toDate())
                  .inSeconds;

              // If pulse is older than 60 seconds, they are a GHOST. Hide them.
              return secondsSincePulse < 60;
            }).toList();

            if (activeDoctors.isEmpty) {
              return _buildNoDoctorsFound();
            }

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: activeDoctors.length,
              itemBuilder: (context, index) {
                var docData =
                    activeDoctors[index].data() as Map<String, dynamic>;
                var docId = activeDoctors[index].id;

                // --- 🕒 CALCULATE ACCURATE STATUS ---
                Timestamp lastPulse = docData['lastPresence'];
                int secondsAgo = DateTime.now()
                    .difference(lastPulse.toDate())
                    .inSeconds;

                // Show "Active now" for very fresh pulses, otherwise show seconds
                String activityStatus = secondsAgo < 5
                    ? "Active now"
                    : "Active ${secondsAgo}s ago";

                final doctor = LocalDoctor(
                  id: docId,
                  name: docData['fullName'] ?? 'Dr. Specialist',
                  specialty: docData['specialization'] ?? _finalSpecialty,
                  photoUrl: docData['profileImage'] ?? docData['image'] ?? '',
                  bio: docData['bio'] ?? 'Dedicated healthcare professional.',
                  rating: (docData['rating'] ?? 5.0).toDouble(),
                  availableNow: true,
                  fee: docData['fee'] ?? docData['consultationFee'] ?? 1000,
                );

                return GestureDetector(
                  onTap: () => setState(() => _matchedDoctor = doctor),
                  child: Stack(
                    children: [
                      _doctorCard(doctor, _matchedDoctor?.id == docId),
                      Positioned(
                        top: 20,
                        right: 20,
                        child: _buildPresenceBadge(activityStatus),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  // Helper to keep the code clean
  Widget _buildNoDoctorsFound() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        "No specialists are currently active for '$_finalSpecialty'. Please try again in a few moments.",
        style: TextStyle(
          color: Colors.orange.shade900,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildPresenceBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.green.shade600,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.circle, size: 8, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            status,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmation() {
    if (_matchedDoctor == null)
      return const Center(child: Text('No doctor selected.'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Confirm Consultation',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        _doctorCard(_matchedDoctor!, true),
        const SizedBox(height: 12),
        Text(
          'Mode: ${_selectedMode?.name.toUpperCase()}',
          style: const TextStyle(fontSize: 14),
        ),
        Text(
          'Estimated fee: KES ${_matchedDoctor!.fee}',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Text(
          'Symptoms: ${_symptomsController.text.trim()}',
          style: const TextStyle(color: Colors.black54),
        ),
      ],
    );
  }

  Widget _doctorCard(LocalDoctor d, bool isSelected) {
    return Card(
      elevation: isSelected ? 4 : 1,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected ? _primaryBlue : Colors.transparent,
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
              leading: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.grey[200],
                ),
                child: ClipOval(
                  child: d.photoUrl.isNotEmpty
                      ? Image.network(
                          d.photoUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Center(
                            child: Text(
                              d.name[0],
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: _primaryBlue,
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            d.name[0],
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: _primaryBlue,
                            ),
                          ),
                        ),
                ),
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
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _primaryBlue,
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
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black87,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconForSpecialty(String s) {
    final map = {
      'General Practitioner': Icons.medical_services,
      'Dermatologist': Icons.healing,
      'Pediatrician': Icons.child_care,
      'Psychologist': Icons.psychology,
      'Obstetrics/Gynecology': Icons.female,
      'Cardiology': Icons.favorite,
      'Other': Icons.search,
    };
    return map[s] ?? Icons.local_hospital;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Consult a Doctor'),
        backgroundColor: _primaryBlue,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12),
          child: Column(
            children: [
              _buildStepHeader(),
              const SizedBox(height: 8),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      if (_step == 0) _buildChooseSpecialty(),
                      if (_step == 1) _buildChooseMode(),
                      if (_step == 2) _buildSymptomsInput(),
                      if (_step == 3) _buildLiveDoctorSearch(),
                      if (_step == 4) _buildConfirmation(),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _step == 0 ? null : _prevStep,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14.0),
                        child: Text('Back'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _step == 4
                            ? _accentGreen
                            : _primaryBlue,
                      ),
                      onPressed: _isMatching ? null : _nextStep,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14.0),
                        child: Text(
                          _isMatching
                              ? 'Requesting...'
                              : (_step == 4 ? 'Confirm & Start' : 'Next'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WaitingRoomScreen extends StatelessWidget {
  final String sessionId;
  final LocalDoctor doctor;
  final ConsultationMode mode;

  const WaitingRoomScreen({
    required this.sessionId,
    required this.doctor,
    required this.mode,
    super.key,
  });

  // 1. ATOMIC CLEANUP: Tell doctor to stop ringing if patient cancels
  Future<void> _cancelConsultation(BuildContext context) async {
    try {
      await FirebaseFirestore.instance
          .collection('consultations')
          .doc(sessionId)
          .update({'status': 'cancelled'});
      if (context.mounted) Navigator.pop(context);
    } catch (e) {
      debugPrint("Cancel failed: $e");
      if (context.mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Waiting Room'),
        backgroundColor: const Color(0xFF1976D2),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('consultations')
            .doc(sessionId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());

          final data = snapshot.data!.data() as Map<String, dynamic>?;
          final status = data?['status'] ?? 'pending';

          // 2. AUTO-JUMP LOGIC: Navigate immediately when doctor accepts
          if (status == 'accepted' && data?['patientToken'] != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => VideoConsultationScreen(
                    sessionId: sessionId,
                    doctorName: doctor.name,
                    appId: data!['agoraAppId'] ?? "",
                    token: data['patientToken'] ?? "",
                  ),
                ),
              );
            });
          }

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.blue.shade50,
                    child: Icon(
                      status == 'accepted'
                          ? Icons.check_circle
                          : Icons.person_search,
                      size: 50,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    status == 'accepted'
                        ? "${doctor.name} is ready!"
                        : "Waiting for ${doctor.name}...",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  if (status == 'pending') ...[
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    const Text(
                      "Searching for your specialist...",
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],
                  if (status == 'accepted')
                    const Text(
                      "Connecting to secure server...",
                      style: TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  const SizedBox(height: 40),
                  OutlinedButton(
                    onPressed: () => _cancelConsultation(context),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.redAccent),
                      foregroundColor: Colors.redAccent,
                      minimumSize: const Size(200, 45),
                    ),
                    child: const Text("Cancel Request"),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
