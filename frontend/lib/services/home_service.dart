import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

class HomeService {
 static const String baseUrl = AppConfig.apiUrl;

  static Future<Map<String, dynamic>> getDashboard() async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/api/donors/dashboard'));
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

  static Future<Map<String, dynamic>> getTranslations(String language) async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/api/translations/$language'));
      if (res.statusCode == 200) return jsonDecode(res.body);
      return {};
    } catch (e) {
      return {};
    }
  }
}