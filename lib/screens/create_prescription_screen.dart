import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

class CreatePrescriptionScreen extends StatefulWidget {
  const CreatePrescriptionScreen({super.key});

  @override
  State<CreatePrescriptionScreen> createState() =>
      _CreatePrescriptionScreenState();
}

class _CreatePrescriptionScreenState extends State<CreatePrescriptionScreen> {
  final TextEditingController _symptomsController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final List<TextEditingController> _medicationsControllers = [];
  File? uploadedFile;

  @override
  void initState() {
    super.initState();
    _medicationsControllers.add(TextEditingController());
  }

  @override
  void dispose() {
    _symptomsController.dispose();
    _notesController.dispose();
    for (var ctrl in _medicationsControllers) {
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (result != null) {
      setState(() {
        uploadedFile = File(result.files.single.path!);
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        uploadedFile = File(pickedFile.path);
      });
    }
  }

  void _addMedicationField() {
    setState(() {
      _medicationsControllers.add(TextEditingController());
    });
  }

  void _removeMedicationField(int index) {
    setState(() {
      _medicationsControllers[index].dispose();
      _medicationsControllers.removeAt(index);
    });
  }

  void _submitPrescription() {
    if (_symptomsController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Symptoms are required")));
      return;
    }

    // Submission logic here (symptoms, medications, notes, uploadedFile)

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Prescription submitted successfully")),
    );

    // Clear form after submission
    _symptomsController.clear();
    _notesController.clear();
    for (var ctrl in _medicationsControllers) {
      ctrl.clear();
    }
    setState(() {
      uploadedFile = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Create New Prescription"),
        backgroundColor: const Color(0xFF00539B),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Symptoms",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Color(0xFF00539B),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _symptomsController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: "Describe your symptoms here...",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Order Medicine",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Color(0xFF00539B),
              ),
            ),
            const SizedBox(height: 8),
            Column(
              children: List.generate(_medicationsControllers.length, (index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _medicationsControllers[index],
                          decoration: InputDecoration(
                            hintText: "Medicine Name (e.g. Panadol)",
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _removeMedicationField(index),
                      ),
                    ],
                  ),
                );
              }),
            ),
            TextButton.icon(
              onPressed: _addMedicationField,
              icon: const Icon(Icons.add, color: Color(0xFF00539B)),
              label: const Text(
                "Add Medicine",
                style: TextStyle(color: Color(0xFF00539B)),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Add Photos or Reports",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Color(0xFF00539B),
              ),
            ),
            const SizedBox(height: 8),
            if (uploadedFile != null)
              Card(
                color: Colors.grey[100],
                child: ListTile(
                  leading: uploadedFile!.path.endsWith(".pdf")
                      ? const Icon(Icons.picture_as_pdf, color: Colors.red)
                      : Image.file(
                          uploadedFile!,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                        ),
                  title: Text(
                    uploadedFile!.path.split("/").last,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: () {
                      setState(() {
                        uploadedFile = null;
                      });
                    },
                  ),
                ),
              ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text("Take Photo"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00539B),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo),
                    label: const Text("Gallery"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00539B),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _pickFile,
                    icon: const Icon(Icons.upload_file),
                    label: const Text("Upload PDF"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00539B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Additional Notes",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Color(0xFF00539B),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _notesController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: "Any other instructions or notes...",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitPrescription,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  "Upload Prescription",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
