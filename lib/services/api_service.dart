import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

class ApiService {
  // === ZEBRA ===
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

  // === MK ===
  static Future<Map<String, dynamic>?> getMkAccessList(String apiKey) async {
    try {
      final url = 'https://v1mknetwork.com/api/v3/public/access_list';
      final res = await http.get(Uri.parse(url), headers: {'mknetwork-key': apiKey.trim(), 'Accept': 'application/json'});
      Map<String, dynamic> parsed;
      try {
        final decoded = jsonDecode(res.body);
        parsed = (decoded is Map<String, dynamic>) ? decoded : {'_raw_decoded': decoded};
      } catch (e) {
        parsed = {'meta': {'code': -2}, 'message': 'Non-JSON response'};
      }
      parsed['_raw_body'] = res.body;
      parsed['_status_code'] = res.statusCode;
      return parsed;
    } catch (e) {
      return {'meta': {'code': -1}, 'message': 'Exception: $e', '_raw_body': e.toString(), '_status_code': 0};
    }
  }

  static Future<Map<String, dynamic>?> requestMkNumber(String apiKey, String range) async {
    try {
      final res = await http.post(
        Uri.parse('https://v1mknetwork.com/api/v3/public/getnum/number'),
        headers: {'mknetwork-key': apiKey.trim(), 'Content-Type': 'application/json'},
        body: jsonEncode({'range': range}),
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> checkMkStatus(String apiKey, List<int> requestIds) async {
    try {
      final res = await http.post(
        Uri.parse('https://v1mknetwork.com/api/v3/public/check/status'),
        headers: {'mknetwork-key': apiKey.trim(), 'Content-Type': 'application/json'},
        body: jsonEncode({'request_ids': requestIds}),
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  // === STEX SMS ===
  static Future<Map<String, dynamic>?> getStexLiveAccess(String apiKey) async {
    try {
      final res = await http.get(
        Uri.parse('${AppConstants.stexBaseUrl}/liveaccess'),
        headers: {'mauthapi': apiKey.trim(), 'Accept': 'application/json'},
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> requestStexNumber(String apiKey, String range) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.stexBaseUrl}/getnum'),
        headers: {'mauthapi': apiKey.trim(), 'Content-Type': 'application/json'},
        body: jsonEncode({'rid': range}),
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> checkStexOtp(String apiKey) async {
    try {
      final res = await http.get(
        Uri.parse('${AppConstants.stexBaseUrl}/success-otp'),
        headers: {'mauthapi': apiKey.trim(), 'Accept': 'application/json'},
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  // === NEXOR ===
  static Future<Map<String, dynamic>?> getNexorNumbers(String apiKey) async {
    try {
      final uri = Uri.parse('${AppConstants.nexorBaseUrl}/api/sms/numbers').replace(queryParameters: {'client_key': apiKey.trim()});
      final res = await http.get(uri, headers: {'Accept': 'application/json'});
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> getNexorMessage(String apiKey, String number) async {
    try {
      final uri = Uri.parse('${AppConstants.nexorBaseUrl}/api/sms/message').replace(queryParameters: {
        'client_key': apiKey.trim(),
        'number': number.replaceAll('+', '')
      });
      final res = await http.get(uri, headers: {'Accept': 'application/json'});
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
      return null; // 404, 403, etc. means no message
    } catch (e) { return null; }
  }

  // === LAMIX ===
  static Future<Map<String, dynamic>?> getLamixMessages(String token, {int limit = 50}) async {
    try {
      final params = <String, String>{'limit': limit.toString()};
      final uri = Uri.https('panel.lamix.org', '/api/v1/messages', params);
      final res = await http.get(uri, headers: {
        'Authorization': 'Bearer ${token.trim()}',
        'Accept': 'application/json',
      });
      if (res.statusCode == 200) return jsonDecode(res.body);
      return {'_error': true, '_status_code': res.statusCode, '_body': res.body};
    } catch (e) {
      return {'_error': true, '_message': e.toString(), '_status_code': 0};
    }
  }

  static Future<Map<String, dynamic>?> getLamixNumbers(String token, {String? after, int limit = 500}) async {
    try {
      final params = <String, String>{'limit': limit.toString()};
      if (after != null && after.isNotEmpty) params['after'] = after;
      final uri = Uri.https('panel.lamix.org', '/api/v1/numbers', params);
      final res = await http.get(uri, headers: {
        'Authorization': 'Bearer ${token.trim()}',
        'Accept': 'application/json',
      });
      if (res.statusCode == 200) return jsonDecode(res.body);
      return {'_error': true, '_status_code': res.statusCode, '_body': res.body};
    } catch (e) {
      return {'_error': true, '_message': e.toString(), '_status_code': 0};
    }
  }

  static Future<Map<String, dynamic>?> getLamixRanges(String token) async {
    try {
      final uri = Uri.https('panel.lamix.org', '/api/v1/ranges');
      final res = await http.get(uri, headers: {
        'Authorization': 'Bearer ${token.trim()}',
        'Accept': 'application/json',
      });
      if (res.statusCode == 200) return jsonDecode(res.body);
      return {'_error': true, '_status_code': res.statusCode, '_body': res.body};
    } catch (e) {
      return {'_error': true, '_message': e.toString(), '_status_code': 0};
    }
  }
}
