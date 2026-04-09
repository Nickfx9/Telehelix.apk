import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

// Import the new screen
import 'create_prescription_screen.dart';

class OrderMedicineScreen extends StatefulWidget {
  const OrderMedicineScreen({super.key});

  @override
  State<OrderMedicineScreen> createState() => _OrderMedicineScreenState();
}

class Pharmacy {
  final String name;
  final String address;
  final double latitude;
  final double longitude;

  Pharmacy({
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
  });
}

class _OrderMedicineScreenState extends State<OrderMedicineScreen> {
  File? uploadedPrescription;
  bool isPdf = false; // track if uploaded file is a PDF
  String? selectedPharmacy;
  Position? currentPosition;

  final List<Pharmacy> pharmacies = [
    Pharmacy(
      name: "City Pharmacy",
      address: "Moi Avenue, Nairobi",
      latitude: -1.28333,
      longitude: 36.81667,
    ),
    Pharmacy(
      name: "HealthPlus Pharmacy",
      address: "Kenyatta Avenue, Nairobi",
      latitude: -1.2884,
      longitude: 36.8233,
    ),
    Pharmacy(
      name: "WellCare Pharmacy",
      address: "Westlands, Nairobi",
      latitude: -1.2642,
      longitude: 36.8148,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _detectLocation();
  }

  Future<void> _detectLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }

      if (permission == LocationPermission.deniedForever) return;

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      setState(() {
        currentPosition = position;
      });
    } catch (e) {
      debugPrint("Location error: $e");
    }
  }

  Future<void> _uploadFromCamera() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.camera);
    if (pickedFile != null) {
      setState(() {
        uploadedPrescription = File(pickedFile.path);
        isPdf = false;
      });
      Navigator.pop(context);
    }
  }

  Future<void> _uploadFromGallery() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        uploadedPrescription = File(pickedFile.path);
        isPdf = false;
      });
      Navigator.pop(context);
    }
  }

  Future<void> _uploadFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result != null) {
      setState(() {
        uploadedPrescription = File(result.files.single.path!);
        isPdf = true;
      });
    }
    Navigator.pop(context);
  }

  void _showUploadOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFF00539B)),
                title: const Text("Take a Photo"),
                onTap: _uploadFromCamera,
              ),
              ListTile(
                leading: const Icon(Icons.photo, color: Color(0xFF00539B)),
                title: const Text("Upload from Gallery"),
                onTap: _uploadFromGallery,
              ),
              ListTile(
                leading: const Icon(
                  Icons.picture_as_pdf,
                  color: Color(0xFF00539B),
                ),
                title: const Text("Upload PDF"),
                onTap: _uploadFile,
              ),
            ],
          ),
        );
      },
    );
  }

  void _openCreatePrescriptionScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreatePrescriptionScreen()),
    );
  }

  void _sendToPharmacy(String pharmacyName) {
    setState(() {
      selectedPharmacy = pharmacyName;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Prescription sent to $pharmacyName")),
    );
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    await launchUrl(launchUri);
  }

  Future<void> _startChat() async {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("In-app chat coming soon!")));
  }

  double _calculateDistance(double lat, double lon) {
    if (currentPosition == null) return double.infinity;
    return Geolocator.distanceBetween(
      currentPosition!.latitude,
      currentPosition!.longitude,
      lat,
      lon,
    );
  }

  @override
  Widget build(BuildContext context) {
    List<Pharmacy> sortedPharmacies = List.from(pharmacies);
    sortedPharmacies.sort(
      (a, b) => _calculateDistance(
        a.latitude,
        a.longitude,
      ).compareTo(_calculateDistance(b.latitude, b.longitude)),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Order Medicine"),
        centerTitle: true,
        backgroundColor: const Color(0xFF00539B),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            const SizedBox(height: 10),
            const Text(
              "Upload or Create Prescription",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF00539B),
              ),
            ),
            const SizedBox(height: 16),

            // Upload card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.upload_file,
                  color: Color(0xFF00539B),
                ),
                title: const Text("Upload Prescription"),
                onTap: _showUploadOptions,
              ),
            ),

            // Preview uploaded prescription
            if (uploadedPrescription != null) ...[
              const SizedBox(height: 16),
              const Text(
                "Preview",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF00539B),
                ),
              ),
              const SizedBox(height: 8),
              isPdf
                  ? Card(
                      elevation: 2,
                      child: ListTile(
                        leading: const Icon(
                          Icons.picture_as_pdf,
                          color: Colors.red,
                        ),
                        title: Text(uploadedPrescription!.path.split('/').last),
                      ),
                    )
                  : Image.file(
                      uploadedPrescription!,
                      height: 200,
                      fit: BoxFit.contain,
                    ),
            ],

            const SizedBox(height: 14),

            // Create prescription card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                leading: const Icon(Icons.note_add, color: Colors.green),
                title: const Text("Create New Prescription"),
                onTap: _openCreatePrescriptionScreen,
              ),
            ),

            const SizedBox(height: 28),
            const Text(
              "Nearby Pharmacies",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF00539B),
              ),
            ),
            const SizedBox(height: 12),

            Column(
              children: sortedPharmacies.map((pharmacy) {
                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFE6F2FA),
                      child: Icon(
                        Icons.local_pharmacy,
                        color: Color(0xFF00539B),
                      ),
                    ),
                    title: Text(pharmacy.name),
                    subtitle: Text(
                      pharmacy.address,
                      style: const TextStyle(color: Colors.black54),
                    ),
                    trailing: Wrap(
                      spacing: 8,
                      children: [
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00539B),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: uploadedPrescription == null
                              ? null
                              : () => _sendToPharmacy(pharmacy.name),
                          child: const Text("Send"),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.phone,
                            color: Color(0xFF00539B),
                          ),
                          onPressed: () => _makePhoneCall("+254700000000"),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chat, color: Colors.green),
                          onPressed: _startChat,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
