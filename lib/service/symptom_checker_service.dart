// lib/services/symptom_checker_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class SymptomCheckerService {
  /// Choose a sensible default base URL depending on runtime environment.
  static String _defaultBaseUrl() {
    // Keeping your specific IP address as the default
    return 'http://192.168.0.102:8000';
  }

  /// Call the backend. You can override baseUrl for a physical device (use your PC LAN IP).
  static Future<String> checkSymptoms(
    String symptoms, {
    String? baseUrl,
  }) async {
    final url = Uri.parse('${baseUrl ?? _defaultBaseUrl()}/check-symptoms');

    // ✅ Convert user input string into a clean list
    final symptomsList = symptoms
        .split(
          RegExp(r'[,;\n]'),
        ) // allow comma, semicolon, or newline as separators
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    // ✅ Build the body as proper JSON
    final body = jsonEncode({'symptoms': symptomsList});

    // 📝 Debug log (will show in Flutter console)
    print("📤 Sending request to $url with body: $body");

    try {
      final resp = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      print("📥 Response [${resp.statusCode}]: ${resp.body}");

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);

        // Handle AI-style response
        if (data['advice'] != null) {
          return data['advice'].toString();
        }

        // Handle rule-based response
        if (data['possible_conditions'] != null) {
          final conditions = (data['possible_conditions'] as List).join(', ');
          final urgency = data['urgency'] ?? 'unknown';
          final nextSteps = (data['next_steps'] as List).join(', ');

          return "Possible conditions: $conditions\n"
              "Urgency: $urgency\n"
              "Next steps: $nextSteps";
        }

        return '⚠️ Unexpected response format from server.';
      } else {
        throw Exception(
          '❌ Server error ${resp.statusCode}: Unable to process symptoms',
        );
      }
    } catch (e) {
      throw Exception('🚨 Request failed: $e');
    }
  }
}
