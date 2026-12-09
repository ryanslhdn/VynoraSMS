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

  // --- MK NETWORK: Defensive parsing + raw body preserved ---
  static Future<Map<String, dynamic>?> getMkAccessList(String apiKey) async {
    try {
      // NO limit param — let API use default (avoid potential API bug)
      final url = 'https://v1mknetwork.com/api/v3/public/access_list';
      debugPrint('MK URL: $url');

      final res = await http.get(
        Uri.parse(url),
        headers: {
          'mknetwork-key': apiKey.trim(),
          'Accept': 'application/json',
        },
      );

      debugPrint('MK Status: ${res.statusCode}');
      debugPrint('MK Body (first 800 chars): ${res.body.length > 800 ? res.body.substring(0, 800) : res.body}');

      Map<String, dynamic> parsed;
      try {
        final decoded = jsonDecode(res.body);
        parsed = (decoded is Map<String, dynamic>) ? decoded : {'_raw_decoded': decoded};
      } catch (e) {
        parsed = {'meta': {'code': -2}, 'message': 'Non-JSON response'};
      }

      // Attach raw body + status for debug
      parsed['_raw_body'] = res.body;
      parsed['_status_code'] = res.statusCode;
      return parsed;
    } catch (e) {
      debugPrint('MK exception: $e');
      return {
        'meta': {'code': -1},
        'message': 'Exception: $e',
        '_raw_body': e.toString(),
        '_status_code': 0,
      };
    }
  }

  static Future<Map<String, dynamic>?> requestMkNumber(String apiKey, String range) async {
    try {
      final res = await http.post(
        Uri.parse('https://v1mknetwork.com/api/v3/public/getnum/number'),
        headers: {
          'mknetwork-key': apiKey.trim(),
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'range': range}),
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> checkMkStatus(String apiKey, int requestId) async {
    try {
      final res = await http.post(
        Uri.parse('https://v1mknetwork.com/api/v3/public/check/status'),
        headers: {
          'mknetwork-key': apiKey.trim(),
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'request_ids': [requestId]}),
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }
}
