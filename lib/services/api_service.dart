import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

class ApiService {
  // ==========================================
  // === BACKEND VERCEL APIs (Lamix & Nexor) ===
  // ==========================================
  static Future<Map<String, dynamic>?> login(String username) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username}),
      );
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) { return null; }
    return null;
  }

  static Future<Map<String, dynamic>?> getBackendNumber(String token, String server) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/get-number'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': token, 'server': server}),
      );
      if (res.statusCode == 200) return jsonDecode(res.body);
      return {'error': 'No numbers available'};
    } catch (e) { return {'error': e.toString()}; }
  }

  static Future<List<dynamic>?> checkBackendOtp(String token) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/check-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': token}),
      );
      if (res.statusCode == 200) return jsonDecode(res.body)['results'];
    } catch (e) { return null; }
    return null;
  }

  // FITUR BARU: Hapus nomor dari antrean backend (Vercel)
  static Future<bool> deleteBackendNumber(String token, String number) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/delete-number'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': token, 'number': number}),
      );
      return res.statusCode == 200;
    } catch (e) { return false; }
  }

  static Future<List<dynamic>?> getNotifications() async {
    try {
      final res = await http.get(Uri.parse('${AppConstants.backendUrl}/notifications'));
      if (res.statusCode == 200) return jsonDecode(res.body)['notifications'];
    } catch (e) { return null; }
    return null;
  }

  // ==========================================
  // === ADMIN APIs ===
  // ==========================================
  static Future<List<dynamic>?> getUsers() async {
    try {
      final res = await http.get(Uri.parse('${AppConstants.backendUrl}/admin/users?adminSecret=${AppConstants.adminSecret}'));
      if (res.statusCode == 200) return jsonDecode(res.body)['users'];
      return [];
    } catch (e) { return null; }
  }

  static Future<bool> sendBroadcast(String message) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/admin/broadcast'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'adminSecret': AppConstants.adminSecret, 'message': message}),
      );
      return res.statusCode == 200;
    } catch (e) { return false; }
  }

  static Future<String?> adminSync(String type, String apiKey) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/admin/sync'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'adminSecret': AppConstants.adminSecret, 'type': type, 'apiKey': apiKey}),
      );
      if (res.statusCode == 200) return jsonDecode(res.body)['message'];
    } catch (e) { return null; }
    return null;
  }

  static Future<bool> adminClear(String type) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/admin/clear'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'adminSecret': AppConstants.adminSecret, 'type': type}),
      );
      return res.statusCode == 200;
    } catch (e) { return false; }
  }

  // ==========================================
  // === STANDALONE APIs (Zebra, MK, Stex) ===
  // ==========================================
  static Future<Map<String, dynamic>?> getZebraLiveAccess(String apiKey) async {
    try {
      final res = await http.get(Uri.parse('https://api.zebrasms.com/api/v1/publicapi/liveaccess'), headers: {'MAuth': apiKey});
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> requestZebraNumber(String apiKey, String range) async {
    try {
      final res = await http.post(Uri.parse('https://api.zebrasms.com/api/v1/publicapi/getnum'), headers: {'MAuth': apiKey, 'Content-Type': 'application/json'}, body: jsonEncode({'range': range}));
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> checkZebraUpdates(String apiKey) async {
    try {
      final res = await http.get(Uri.parse('https://api.zebrasms.com/api/v1/publicapi/getupdate'), headers: {'MAuth': apiKey});
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> getMkAccessList(String apiKey) async {
    try {
      final res = await http.get(Uri.parse('https://v1mknetwork.com/api/v3/public/access_list'), headers: {'mknetwork-key': apiKey.trim(), 'Accept': 'application/json'});
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> requestMkNumber(String apiKey, String range) async {
    try {
      final res = await http.post(Uri.parse('https://v1mknetwork.com/api/v3/public/getnum/number'), headers: {'mknetwork-key': apiKey.trim(), 'Content-Type': 'application/json'}, body: jsonEncode({'range': range}));
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> checkMkStatus(String apiKey, List<int> requestIds) async {
    try {
      final res = await http.post(Uri.parse('https://v1mknetwork.com/api/v3/public/check/status'), headers: {'mknetwork-key': apiKey.trim(), 'Content-Type': 'application/json'}, body: jsonEncode({'request_ids': requestIds}));
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> getStexLiveAccess(String apiKey) async {
    try {
      final res = await http.get(Uri.parse('${AppConstants.stexBaseUrl}/liveaccess'), headers: {'mauthapi': apiKey.trim(), 'Accept': 'application/json'});
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> requestStexNumber(String apiKey, String range) async {
    try {
      final res = await http.post(Uri.parse('${AppConstants.stexBaseUrl}/getnum'), headers: {'mauthapi': apiKey.trim(), 'Content-Type': 'application/json'}, body: jsonEncode({'rid': range}));
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> checkStexOtp(String apiKey) async {
    try {
      final res = await http.get(Uri.parse('${AppConstants.stexBaseUrl}/success-otp'), headers: {'mauthapi': apiKey.trim(), 'Accept': 'application/json'});
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }
}
