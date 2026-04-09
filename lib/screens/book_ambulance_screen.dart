// lib/screens/book_ambulance_screen.dart
import 'package:flutter/material.dart';

class BookAmbulanceScreen extends StatefulWidget {
  const BookAmbulanceScreen({super.key});

  @override
  State<BookAmbulanceScreen> createState() => _BookAmbulanceScreenState();
}

class _BookAmbulanceScreenState extends State<BookAmbulanceScreen> {
  int _step = 0;

  String? _ambulanceType;
  String? _pickupLocation;
  String? _destination;
  String? _urgency;

  final List<Map<String, dynamic>> ambulanceTypes = [
    {"title": "Basic Life Support", "icon": Icons.local_hospital},
    {"title": "Advanced Life Support", "icon": Icons.health_and_safety},
    {"title": "Wheelchair Ambulance", "icon": Icons.accessible},
  ];

  final List<String> urgencyOptions = [
    "Immediate",
    "Within 30 min",
    "Schedule",
  ];

  void _nextStep() {
    setState(() {
      if (_step < 4) _step++;
    });
  }

  void _previousStep() {
    setState(() {
      if (_step > 0) _step--;
    });
  }

  Widget _buildStepContent() {
    switch (_step) {
      case 0:
        return _buildAmbulanceTypeStep();
      case 1:
        return _buildPickupStep();
      case 2:
        return _buildDestinationStep();
      case 3:
        return _buildUrgencyStep();
      case 4:
        return _buildConfirmationStep();
      default:
        return const SizedBox();
    }
  }

  Widget _buildAmbulanceTypeStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Select Ambulance Type",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: ambulanceTypes.map((type) {
              return GestureDetector(
                onTap: () {
                  setState(() => _ambulanceType = type['title']);
                  _nextStep();
                },
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 3,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(type['icon'], size: 48, color: Colors.blue),
                        const SizedBox(height: 10),
                        Text(
                          type['title'],
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildPickupStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Enter Pickup Location",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        TextField(
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: "e.g. Nairobi, Westlands",
            prefixIcon: Icon(Icons.location_on),
          ),
          onChanged: (val) => _pickupLocation = val,
        ),
        const Spacer(),
        ElevatedButton(
          onPressed: _pickupLocation != null && _pickupLocation!.isNotEmpty
              ? _nextStep
              : null,
          child: const Text("Continue"),
        ),
      ],
    );
  }

  Widget _buildDestinationStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Enter Destination (Hospital/Clinic)",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        TextField(
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: "e.g. Kenyatta Hospital",
            prefixIcon: Icon(Icons.local_hospital),
          ),
          onChanged: (val) => _destination = val,
        ),
        const Spacer(),
        ElevatedButton(
          onPressed: _destination != null && _destination!.isNotEmpty
              ? _nextStep
              : null,
          child: const Text("Continue"),
        ),
      ],
    );
  }

  Widget _buildUrgencyStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Choose Urgency",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Column(
          children: urgencyOptions.map((option) {
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                leading: const Icon(Icons.access_time, color: Colors.blue),
                title: Text(option),
                onTap: () {
                  setState(() => _urgency = option);
                  _nextStep();
                },
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildConfirmationStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Confirm Ambulance Request",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Type: $_ambulanceType"),
                Text("Pickup: $_pickupLocation"),
                Text("Destination: $_destination"),
                Text("Urgency: $_urgency"),
              ],
            ),
          ),
        ),
        const Spacer(),
        ElevatedButton(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Ambulance booked successfully!")),
            );
            Navigator.pop(context);
          },
          child: const Text("Confirm Booking"),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Book Ambulance"),
        backgroundColor: Colors.blue,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1976D2), Color(0xFF6A1B9A)], // Blue → Purple
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                LinearProgressIndicator(
                  value: (_step + 1) / 5,
                  color: Colors.greenAccent,
                  backgroundColor: Colors.white24,
                ),
                const SizedBox(height: 20),
                Expanded(child: _buildStepContent()),
                if (_step > 0 && _step < 4)
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: TextButton(
                      onPressed: _previousStep,
                      child: const Text(
                        "Back",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
