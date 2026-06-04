import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/customer.dart';

class N8nService {
  static const String webhookUrl =
      'https://n8n-onwy.srv1441580.hstgr.cloud/form/e6cb85c5-70f5-481e-827f-a7b14087b9d3';

  static Future<void> sendCustomerData(Customer customer) async {
    try {
      final url = Uri.parse(webhookUrl);
      var request = http.MultipartRequest('POST', url);
      
      final customerData = customer.toMap();
      customerData.forEach((key, value) {
        if (value != null) {
          request.fields[key] = value.toString();
        }
      });

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('Successfully sent customer data to n8n');
      } else {
        print('Failed to send customer data to n8n. Status: ${response.statusCode}');
        print('Response body: ${response.body}');
      }
    } catch (e) {
      print('Error sending customer data to n8n: $e');
    }
  }
}
