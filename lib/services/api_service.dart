import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // --- ZEBRA SMS ---
  static Future<Map<String, dynamic>?> getZebraLiveAccess(String apiKey) async {
    try {
      final res = await http.get(
        Uri.parse('https://api.zebrasms.com/api/v1/publicapi/liveaccess'),
        headers: {'MAuth': apiKey},
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> requestZebraNumber(String apiKey, String range) async {
    try {
      final res = await http.post(
        Uri.parse('https://api.zebrasms.com/api/v1/publicapi/getnum'),
        headers: {'MAuth': apiKey, 'Content-Type': 'application/json'},
        body: jsonEncode({'range': range}),
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> checkZebraUpdates(String apiKey) async {
    try {
      final res = await http.get(
        Uri.parse('https://api.zebrasms.com/api/v1/publicapi/getupdate'),
        headers: {'MAuth': apiKey},
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  // --- MK NETWORK (URL SUDAH DIPERBARUI) ---
  static Future<Map<String, dynamic>?> requestMkNumber(String apiKey, String range) async {
    try {
      final res = await http.post(
        Uri.parse('https://v1mknetwork.com/api/v3/public/getnum/number'), // URL BARU
        headers: {'mknetwork-key': apiKey, 'Content-Type': 'application/json'},
        body: jsonEncode({'range': range}),
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> checkMkStatus(String apiKey, int requestId) async {
    try {
      final res = await http.post(
        Uri.parse('https://v1mknetwork.com/api/v3/public/check/status'), // URL BARU
        headers: {'mknetwork-key': apiKey, 'Content-Type': 'application/json'},
        body: jsonEncode({'request_ids': [requestId]}),
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }
}
