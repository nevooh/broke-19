import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import '../config.dart';

class DashboardService {
  static const String baseUrl = AppConfig.apiUrl;
  static const String wsUrl = AppConfig.wsUrl;

  static Future<Map<String, dynamic>> getDashboard() async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/api/donors/dashboard'));
      if (res.statusCode == 200) return jsonDecode(res.body);
      return {};
    } catch (e) {
      return {};
    }
  }

  static Future<Map<String, dynamic>> getHallOfFame({
    int page = 1,
    String search = '',
  }) async {
    try {
      final url = '$baseUrl/api/donors/hall-of-fame?page=$page&search=$search';
      final res = await http.get(Uri.parse(url));
      if (res.statusCode == 200) return jsonDecode(res.body);
      return {};
    } catch (e) {
      return {};
    }
  }

  static Future<Map<String, dynamic>> getLeaderboard() async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/api/donors/leaderboard'));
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

  static WebSocketChannel connectLive() {
    return WebSocketChannel.connect(Uri.parse(wsUrl));
  }
}