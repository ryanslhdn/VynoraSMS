import 'dart:convert';
import 'package:flutter/foundation.dart';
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
    } catch (e) {
      debugPrint('Zebra LiveAccess error: $e');
      return null;
    }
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

  // --- MK NETWORK (with debug) ---
  static Future<Map<String, dynamic>?> getMkAccessList(String apiKey) async {
    try {
      final url = 'https://v1mknetwork.com/api/v3/public/access_list?limit=100';
      debugPrint('MK AccessList URL: $url');
      debugPrint('MK AccessList Key: ${apiKey.substring(0, apiKey.length > 8 ? 8 : apiKey.length)}...');
      
      final res = await http.get(
        Uri.parse(url),
        headers: {'mknetwork-key': apiKey},
      );
      
      debugPrint('MK AccessList Status: ${res.statusCode}');
      debugPrint('MK AccessList Body: ${res.body.length > 300 ? res.body.substring(0, 300) : res.body}');
      
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
      
      // If not 200, still try to parse for error message
      try {
        return jsonDecode(res.body);
      } catch (_) {
        return {'meta': {'code': res.statusCode}, 'message': 'HTTP ${res.statusCode}'};
      }
    } catch (e) {
      debugPrint('MK AccessList exception: $e');
      return {'meta': {'code': -1}, 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>?> requestMkNumber(String apiKey, String range) async {
    try {
      final res = await http.post(
        Uri.parse('https://v1mknetwork.com/api/v3/public/getnum/number'),
        headers: {'mknetwork-key': apiKey, 'Content-Type': 'application/json'},
        body: jsonEncode({'range': range}),
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> checkMkStatus(String apiKey, int requestId) async {
    try {
      final res = await http.post(
        Uri.parse('https://v1mknetwork.com/api/v3/public/check/status'),
        headers: {'mknetwork-key': apiKey, 'Content-Type': 'application/json'},
        body: jsonEncode({'request_ids': [requestId]}),
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }
}
