// lib/features/e_prescription.dart
import 'package:flutter/material.dart';

class EPrescriptionScreen extends StatelessWidget {
  const EPrescriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("E-Prescription"),
        backgroundColor: Colors.teal,
      ),
      body: const Center(
        child: Text(
          "💊 Manage your digital prescriptions here",
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
