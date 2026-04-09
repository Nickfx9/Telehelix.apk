import 'package:flutter/material.dart';

class ProfileTab extends StatelessWidget {
  final String fullName;
  final String email;
  final String phone;

  const ProfileTab({
    super.key,
    required this.fullName,
    required this.email,
    required this.phone,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Profile")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Full Name",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text(fullName, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 20),
            const Text(
              "Email",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text(email, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 20),
            const Text(
              "Phone Number",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text(phone, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () {
                // TODO: Add edit profile functionality later
              },
              child: const Text("Edit Profile"),
            ),
          ],
        ),
      ),
    );
  }
}
