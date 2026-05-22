import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

class DonateService {
   static const String baseUrl = AppConfig.apiUrl;

  static Future<Map<String, dynamic>> getTranslations(String language) async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/api/translations/$language'));
      if (res.statusCode == 200) return jsonDecode(res.body);
      return {};
    } catch (e) {
      return {};
    }
  }

  static Future<Map<String, dynamic>> getConfig() async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/api/config'));
      if (res.statusCode == 200) return jsonDecode(res.body);
      return {};
    } catch (e) {
      return {};
    }
  }

  static Future<Map<String, dynamic>> initializePayment({
    required String name,
    required String email,
    required double amount,
    required String language,
    String? giftedTo,
    String? message,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/api/payments/initialize'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'email': email,
          'amount': amount,
          'language': language,
          'gifted_to': giftedTo,
          'message': message,
          'currency': 'USD',
        }),
      );
      return jsonDecode(res.body);
    } catch (e) {
      return {'error': 'Payment failed'};
    }
  }

  static Future<Map<String, dynamic>> checkPayment(String invoiceId) async {
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/api/payments/status/$invoiceId'),
      );
      if (res.statusCode == 200) return jsonDecode(res.body);
      return {};
    } catch (e) {
      return {};
    }
  }
}