// lib/features/symptom_checker_screen.dart
import 'package:flutter/material.dart';
import '../service/symptom_checker_service.dart';

class SymptomCheckerScreen extends StatefulWidget {
  // Optional: allow overriding backend base URL (useful for testing on a physical phone)
  final String? baseUrl;
  const SymptomCheckerScreen({Key? key, this.baseUrl}) : super(key: key);

  @override
  State<SymptomCheckerScreen> createState() => _SymptomCheckerScreenState();
}

class _SymptomCheckerScreenState extends State<SymptomCheckerScreen> {
  final TextEditingController _controller = TextEditingController();
  String? _advice;
  String? _error;
  bool _loading = false;

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Please describe your symptoms.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _advice = null;
    });

    try {
      final resp = await SymptomCheckerService.checkSymptoms(
        text,
        baseUrl: widget.baseUrl,
      );
      setState(() => _advice = resp);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildResult() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null)
      return Text(_error!, style: const TextStyle(color: Colors.red));
    if (_advice == null) return const Text('Result will appear here.');
    return SelectableText(_advice!);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Symptom Checker')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // Input
              TextField(
                controller: _controller,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText:
                      'Describe your symptoms (e.g. fever, cough, headache)...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _loading ? null : _submit,
                      icon: const Icon(Icons.health_and_safety),
                      label: _loading
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Check Symptoms'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Result card
              Expanded(
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: SingleChildScrollView(child: _buildResult()),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
