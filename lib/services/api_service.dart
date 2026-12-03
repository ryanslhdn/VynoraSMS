import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // --- ZEBRA SMS ---
  static Future<Map<String, dynamic>?> getZebraNumber(String apiKey, String range) async {
    final url = Uri.parse('https://api.zebrasms.com/api/v1/publicapi/getnum');
    try {
      final response = await http.post(
        url,
        headers: {
          'MAuth': apiKey,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'range': range}),
      );
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (e) {
      print("Zebra Error: $e");
    }
    return null;
  }

  static Future<Map<String, dynamic>?> getZebraUpdates(String apiKey) async {
    final url = Uri.parse('https://api.zebrasms.com/api/v1/publicapi/getupdate');
    try {
      final response = await http.get(url, headers: {'MAuth': apiKey});
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (e) {
      print("Zebra Update Error: $e");
    }
    return null;
  }

  // --- MK NETWORK ---
  static Future<Map<String, dynamic>?> getMkNumber(String apiKey, String range) async {
    final url = Uri.parse('https://mknetworkbd.com/api/v3/public/getnum/number');
    try {
      final response = await http.post(
        url,
        headers: {
          'mknetwork-key': apiKey,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'range': range}),
      );
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (e) {
      print("MK Error: $e");
    }
    return null;
  }

  static Future<Map<String, dynamic>?> checkMkStatus(String apiKey, List<int> requestIds) async {
    final url = Uri.parse('https://mknetworkbd.com/api/v3/public/check/status');
    try {
      final response = await http.post(
        url,
        headers: {
          'mknetwork-key': apiKey,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'request_ids': requestIds}),
      );
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (e) {
      print("MK Status Error: $e");
    }
    return null;
  }
}
