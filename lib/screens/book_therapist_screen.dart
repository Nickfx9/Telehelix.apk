import 'package:flutter/material.dart';

// --------------------
// Color & style tokens
// --------------------
const Color kPrimaryBlue = Color(0xFF0B63B7);
const Color kAccentGreen = Color(0xFF2EC4B6);
const Color kCloudWhite = Color(0xFFF6FBFF);
const Color kCardWhite = Colors.white;

// --------------------
// Simple Therapist model
// --------------------
class Therapist {
  final String id;
  final String name;
  final String specialty;
  final int years;
  final double rating;
  final double price;

  Therapist({
    required this.id,
    required this.name,
    required this.specialty,
    required this.years,
    required this.rating,
    required this.price,
  });
}

// --------------------
// BookTherapistCard
// (Place on HomeScreen)
// --------------------
class BookTherapistCard extends StatelessWidget {
  const BookTherapistCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(16)),
          color: kCardWhite,
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    kPrimaryBlue.withOpacity(0.95),
                    kAccentGreen.withOpacity(0.95),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: kPrimaryBlue.withOpacity(0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.psychology,
                color: Colors.white,
                size: 36,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Book a Therapist",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Professional mental health support",
                    style: TextStyle(color: Colors.grey[700], fontSize: 13),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const BookTherapistScreen(),
                  ),
                );
              },
              child: const Text(
                "Book Now",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --------------------
// BookTherapistScreen
// --------------------
class BookTherapistScreen extends StatefulWidget {
  const BookTherapistScreen({super.key});

  @override
  State<BookTherapistScreen> createState() => _BookTherapistScreenState();
}

class _BookTherapistScreenState extends State<BookTherapistScreen> {
  int _currentStep = 0;

  final List<String> _therapyTypes = [
    'Stress',
    'Anxiety',
    'Depression',
    'Relationship',
    'Family',
    'Teen',
    'Other',
  ];
  String _selectedTherapy = 'Stress';

  final List<String> _modes = ['Video', 'Audio', 'In-Person'];
  String _selectedMode = 'Video';

  String _genderPref = 'No preference';
  String _languagePref = 'English';
  final List<String> _languages = ['English', 'Swahili'];

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String? _selectedClinic;

  late final List<Therapist> _therapists;
  Therapist? _chosenTherapist;

  @override
  void initState() {
    super.initState();
    _therapists = [
      Therapist(
        id: 't1',
        name: 'Dr. Amina Njoroge',
        specialty: 'Anxiety & Depression',
        years: 7,
        rating: 4.8,
        price: 18.0,
      ),
      Therapist(
        id: 't2',
        name: 'Mr. John Mwangi',
        specialty: 'Couples & Relationship',
        years: 5,
        rating: 4.6,
        price: 15.0,
      ),
      Therapist(
        id: 't3',
        name: 'Ms. Grace Odhiambo',
        specialty: 'Teen Therapy',
        years: 4,
        rating: 4.7,
        price: 12.0,
      ),
    ];
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? const TimeOfDay(hour: 10, minute: 0),
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  void _onStepContinue() {
    if (_currentStep < 5) {
      if (_currentStep == 4 && _chosenTherapist == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Please choose a therapist to continue"),
          ),
        );
        return;
      }
      setState(() => _currentStep += 1);
    } else {
      _confirmBooking();
    }
  }

  void _onStepCancel() {
    if (_currentStep > 0) setState(() => _currentStep -= 1);
  }

  void _confirmBooking() {
    if (_chosenTherapist == null) {
      setState(() => _currentStep = 4);
      return;
    }

    final dateStr = _selectedDate == null
        ? "Not set"
        : '${_selectedDate!.toLocal().toIso8601String().split('T')[0]}';
    final timeStr = _selectedTime == null
        ? "Not set"
        : _selectedTime!.format(context);
    final priceValue = (_chosenTherapist!.price * 120).toStringAsFixed(0);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Confirm Booking"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Session: $_selectedTherapy • $_selectedMode'),
            Text('Therapist: ${_chosenTherapist!.name}'),
            Text('Schedule: $dateStr, $timeStr'),
            if (_selectedMode == 'In-Person')
              Text('Location: ${_selectedClinic ?? "Not set"}'),
            const SizedBox(height: 12),
            Text(
              'Total Price: KES $priceValue',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: kAccentGreen),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Booking Confirmed!")),
              );
              Navigator.pop(context);
            },
            child: const Text("Confirm", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kCloudWhite,
      appBar: AppBar(
        backgroundColor: kPrimaryBlue,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          "Book a Therapist",
          style: TextStyle(color: Colors.white),
        ),
        elevation: 0,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [kPrimaryBlue, kAccentGreen]),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(18),
              ),
            ),
            child: const Row(
              children: [
                Icon(Icons.psychology, color: Colors.white, size: 36),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Personalized Care",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "Find the right expert for your journey",
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Stepper(
                    physics: const NeverScrollableScrollPhysics(),
                    type: StepperType.vertical,
                    currentStep: _currentStep,
                    onStepContinue: _onStepContinue,
                    onStepCancel: _onStepCancel,
                    onStepTapped: (i) => setState(() => _currentStep = i),
                    controlsBuilder: (context, details) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 12.0),
                        child: Row(
                          children: [
                            ElevatedButton(
                              onPressed: details.onStepContinue,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: kPrimaryBlue,
                              ),
                              child: Text(
                                _currentStep == 5 ? "Confirm" : "Next",
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (_currentStep > 0)
                              OutlinedButton(
                                onPressed: details.onStepCancel,
                                child: const Text("Back"),
                              ),
                          ],
                        ),
                      );
                    },
                    steps: [
                      Step(
                        title: const Text("Therapy Type"),
                        content: Wrap(
                          spacing: 8,
                          children: _therapyTypes
                              .map(
                                (t) => ChoiceChip(
                                  label: Text(t),
                                  selected: _selectedTherapy == t,
                                  onSelected: (_) =>
                                      setState(() => _selectedTherapy = t),
                                ),
                              )
                              .toList(),
                        ),
                        isActive: _currentStep >= 0,
                      ),
                      Step(
                        title: const Text("Session Mode"),
                        content: Column(
                          children: _modes
                              .map(
                                (mode) => RadioListTile<String>(
                                  title: Text(mode),
                                  subtitle: Text(
                                    mode == 'In-Person'
                                        ? "Visit our physical clinic"
                                        : "Join via app",
                                  ),
                                  value: mode,
                                  groupValue: _selectedMode,
                                  onChanged: (v) =>
                                      setState(() => _selectedMode = v!),
                                ),
                              )
                              .toList(),
                        ),
                        isActive: _currentStep >= 1,
                      ),
                      Step(
                        title: const Text("Preferences"),
                        content: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Gender Preference"),
                            Row(
                              children: ['No preference', 'Male', 'Female']
                                  .map(
                                    (g) => Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: ChoiceChip(
                                        label: Text(g),
                                        selected: _genderPref == g,
                                        onSelected: (_) =>
                                            setState(() => _genderPref = g),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 12),
                            const Text("Language"),
                            DropdownButton<String>(
                              value: _languagePref,
                              items: _languages
                                  .map(
                                    (l) => DropdownMenuItem(
                                      value: l,
                                      child: Text(l),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _languagePref = v!),
                            ),
                          ],
                        ),
                        isActive: _currentStep >= 2,
                      ),
                      Step(
                        title: const Text("Availability"),
                        content: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_selectedMode == 'In-Person') ...[
                              const Text("Choose Clinic"),
                              Wrap(
                                spacing: 8,
                                children: ['Nairobi Center', 'Westlands Clinic']
                                    .map(
                                      (c) => ChoiceChip(
                                        label: Text(c),
                                        selected: _selectedClinic == c,
                                        onSelected: (_) =>
                                            setState(() => _selectedClinic = c),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: _pickDate,
                                    child: Text(
                                      _selectedDate == null
                                          ? "Select Date"
                                          : "${_selectedDate!.day}/${_selectedDate!.month}",
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: _pickTime,
                                    child: Text(
                                      _selectedTime == null
                                          ? "Select Time"
                                          : _selectedTime!.format(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        isActive: _currentStep >= 3,
                      ),
                      Step(
                        title: const Text("Select Therapist"),
                        content: Column(
                          children: _therapists.map((t) {
                            final selected = _chosenTherapist?.id == t.id;
                            return GestureDetector(
                              onTap: () => setState(() => _chosenTherapist = t),
                              child: Card(
                                color: selected
                                    ? kPrimaryBlue.withOpacity(0.05)
                                    : null,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: selected
                                        ? kPrimaryBlue
                                        : Colors.transparent,
                                  ),
                                ),
                                child: ListTile(
                                  leading: const CircleAvatar(
                                    child: Icon(Icons.person),
                                  ),
                                  title: Text(
                                    t.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text(
                                    "${t.specialty}\n${t.rating} ⭐",
                                  ),
                                  trailing: Text(
                                    "KES ${(t.price * 120).toStringAsFixed(0)}",
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        isActive: _currentStep >= 4,
                      ),
                      Step(
                        title: const Text("Review"),
                        content: Text(
                          "Review your details and tap confirm to book your session with ${_chosenTherapist?.name ?? 'your selected therapist'}.",
                        ),
                        isActive: _currentStep >= 5,
                      ),
                    ],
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
