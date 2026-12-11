import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // GANTI DENGAN URL VERCEL ANDA
  static const String baseUrl = 'https://vynora-backend.vercel.app/api';

  static Future<Map<String, dynamic>?> login(String username) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username}),
      );
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) { return null; }
    return null;
  }

  static Future<Map<String, dynamic>?> getNumber(String token, String server) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/get-number'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': token, 'server': server}),
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<List<dynamic>?> checkOtp(String token) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/check-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': token}),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['results'];
      }
    } catch (e) { return null; }
    return null;
  }
  
  static Future<List<dynamic>?> getNotifications() async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/notifications'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['notifications'];
      }
    } catch (e) { return null; }
    return null;
  }
}
