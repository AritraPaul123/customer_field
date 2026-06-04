import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ScanService {
  static const String _apiKey = String.fromEnvironment('OPENAI_API_KEY', defaultValue: '');
  static const String _baseUrl = 'https://api.openai.com/v1/chat/completions';

  Future<Map<String, String>?> scanBusinessCard(File imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'gpt-4o',
          'messages': [
            {
              'role': 'user',
              'content': [
                {
                  'type': 'text',
                  'text': 'Extract the full name, email address, and contact number from this business card. Return the result in JSON format with exactly these keys: "name", "email", and "phone". For the phone number, only include the digits (and optionally a leading +). If any field is not found, return an empty string for that field. Do not include markdown formatting in your response, just the raw JSON.'
                },
                {
                  'type': 'image_url',
                  'image_url': {
                    'url': 'data:image/jpeg;base64,$base64Image',
                  }
                }
              ]
            }
          ],
          'response_format': {'type': 'json_object'},
          'max_tokens': 300,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'];
        final Map<String, dynamic> result = jsonDecode(content);
        
        return {
          'name': result['name']?.toString() ?? '',
          'email': result['email']?.toString() ?? '',
          'phone': result['phone']?.toString() ?? '',
        };
      } else {
        print('OpenAI API Error: ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error scanning card: $e');
      return null;
    }
  }
}
