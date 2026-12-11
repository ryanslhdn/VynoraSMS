import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

class ApiService {
  // Timeout standar 15 detik agar aplikasi tidak loading selamanya
  static const Duration _timeout = Duration(seconds: 15);

  // ==========================================
  // === BACKEND VERCEL APIs (Lamix & Nexor) ===
  // ==========================================
  static Future<Map<String, dynamic>?> login(String username) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username}),
      ).timeout(_timeout);
      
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
      ).timeout(_timeout);
      
      if (res.statusCode == 200) return jsonDecode(res.body);
      if (res.statusCode == 429) return {'error': 'Limit reached. Max 5 active numbers.'};
      if (res.statusCode == 404) return {'error': 'No numbers available in pool.'};
      if (res.statusCode == 401) return {'error': 'Session expired. Please re-login.'};
      return {'error': 'Server error (HTTP ${res.statusCode}).'};
    } catch (e) { 
      return {'error': 'Connection timeout or network error.'}; 
    }
  }

  static Future<List<dynamic>?> checkBackendOtp(String token) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/check-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': token}),
      ).timeout(_timeout);
      
      if (res.statusCode == 200) return jsonDecode(res.body)['results'];
    } catch (e) { return null; }
    return null;
  }

  static Future<List<dynamic>?> getActiveBackendNumbers(String token) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/active-numbers'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': token}),
      ).timeout(_timeout);
      
      if (res.statusCode == 200) return jsonDecode(res.body)['activeNumbers'];
    } catch (e) { return null; }
    return null;
  }

  static Future<bool> deleteBackendNumber(String token, String number) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/delete-number'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': token, 'number': number}),
      ).timeout(_timeout);
      
      return res.statusCode == 200;
    } catch (e) { return false; }
  }

  static Future<List<dynamic>?> getNotifications() async {
    try {
      final res = await http.get(
        Uri.parse('${AppConstants.backendUrl}/notifications'),
      ).timeout(_timeout);
      
      if (res.statusCode == 200) return jsonDecode(res.body)['notifications'];
    } catch (e) { return null; }
    return null;
  }

  // ==========================================
  // === ADMIN APIs ===
  // ==========================================
  static Future<List<dynamic>?> getUsers() async {
    try {
      final res = await http.get(
        Uri.parse('${AppConstants.backendUrl}/admin/users?adminSecret=${AppConstants.adminSecret}'),
      ).timeout(_timeout);
      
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
      ).timeout(_timeout);
      
      return res.statusCode == 200;
    } catch (e) { return false; }
  }

  static Future<String?> adminSync(String type) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/admin/sync'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'adminSecret': AppConstants.adminSecret, 'type': type}),
      ).timeout(_timeout);
      
      if (res.statusCode == 200) return jsonDecode(res.body)['message'];
      if (res.statusCode == 500) return jsonDecode(res.body)['error']; // Tangkap error asli
    } catch (e) { 
      return "Timeout / Network Error"; 
    }
    return null;
  }

  // PERBAIKAN: Mengembalikan pesan sukses dari backend
  static Future<String?> adminClear(String type) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/admin/clear'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'adminSecret': AppConstants.adminSecret, 'type': type}),
      ).timeout(_timeout);
      
      if (res.statusCode == 200) return jsonDecode(res.body)['message'];
      if (res.statusCode == 500) return "Error: ${jsonDecode(res.body)['error']}";
      return "Failed to clear with status ${res.statusCode}";
    } catch (e) { 
      return "Connection timeout. Try again."; 
    }
  }

  // ==========================================
  // === STANDALONE APIs (Zebra, MK, Stex) ===
  // ==========================================
  static Future<Map<String, dynamic>?> getZebraLiveAccess(String apiKey) async {
    try {
      final res = await http.get(
        Uri.parse('https://api.zebrasms.com/api/v1/publicapi/liveaccess'),
        headers: {'MAuth': apiKey},
      ).timeout(_timeout);
      
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> requestZebraNumber(String apiKey, String range) async {
    try {
      final res = await http.post(
        Uri.parse('https://api.zebrasms.com/api/v1/publicapi/getnum'),
        headers: {'MAuth': apiKey, 'Content-Type': 'application/json'},
        body: jsonEncode({'range': range}),
      ).timeout(_timeout);
      
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> checkZebraUpdates(String apiKey) async {
    try {
      final res = await http.get(
        Uri.parse('https://api.zebrasms.com/api/v1/publicapi/getupdate'),
        headers: {'MAuth': apiKey},
      ).timeout(_timeout);
      
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> getMkAccessList(String apiKey) async {
    try {
      final res = await http.get(
        Uri.parse('https://v1mknetwork.com/api/v3/public/access_list'),
        headers: {'mknetwork-key': apiKey.trim(), 'Accept': 'application/json'},
      ).timeout(_timeout);
      
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> requestMkNumber(String apiKey, String range) async {
    try {
      final res = await http.post(
        Uri.parse('https://v1mknetwork.com/api/v3/public/getnum/number'),
        headers: {'mknetwork-key': apiKey.trim(), 'Content-Type': 'application/json'},
        body: jsonEncode({'range': range}),
      ).timeout(_timeout);
      
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> checkMkStatus(String apiKey, List<int> requestIds) async {
    try {
      final res = await http.post(
        Uri.parse('https://v1mknetwork.com/api/v3/public/check/status'),
        headers: {'mknetwork-key': apiKey.trim(), 'Content-Type': 'application/json'},
        body: jsonEncode({'request_ids': requestIds}),
      ).timeout(_timeout);
      
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> getStexLiveAccess(String apiKey) async {
    try {
      final res = await http.get(
        Uri.parse('${AppConstants.stexBaseUrl}/liveaccess'),
        headers: {'mauthapi': apiKey.trim(), 'Accept': 'application/json'},
      ).timeout(_timeout);
      
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> requestStexNumber(String apiKey, String range) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.stexBaseUrl}/getnum'),
        headers: {'mauthapi': apiKey.trim(), 'Content-Type': 'application/json'},
        body: jsonEncode({'rid': range}),
      ).timeout(_timeout);
      
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> checkStexOtp(String apiKey) async {
    try {
      final res = await http.get(
        Uri.parse('${AppConstants.stexBaseUrl}/success-otp'),
        headers: {'mauthapi': apiKey.trim(), 'Accept': 'application/json'},
      ).timeout(_timeout);
      
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }
}
