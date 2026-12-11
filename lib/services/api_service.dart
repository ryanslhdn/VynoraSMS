import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // URL Backend Vercel Anda
  static const String baseUrl = 'https://vynora-backend.vercel.app/api';

  // ==========================================
  // API UNTUK STANDALONE SERVER (ZEBRA, MK, STEX)
  // ==========================================
  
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

  static Future<Map<String, dynamic>?> getMkAccessList(String apiKey) async {
    try {
      final url = 'https://v1mknetwork.com/api/v3/public/access_list';
      final res = await http.get(Uri.parse(url), headers: {'mknetwork-key': apiKey.trim(), 'Accept': 'application/json'});
      return jsonDecode(res.body);
    } catch (e) { return null; }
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

  static Future<Map<String, dynamic>?> getStexLiveAccess(String apiKey) async {
    try {
      final res = await http.get(
        Uri.parse('https://api.2oo9.cloud/MXS47FLFX0U/tness/@public/api/liveaccess'),
        headers: {'mauthapi': apiKey.trim(), 'Accept': 'application/json'},
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> requestStexNumber(String apiKey, String range) async {
    try {
      final res = await http.post(
        Uri.parse('https://api.2oo9.cloud/MXS47FLFX0U/tness/@public/api/getnum'),
        headers: {'mauthapi': apiKey.trim(), 'Content-Type': 'application/json'},
        body: jsonEncode({'rid': range}),
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  static Future<Map<String, dynamic>?> checkStexOtp(String apiKey) async {
    try {
      final res = await http.get(
        Uri.parse('https://api.2oo9.cloud/MXS47FLFX0U/tness/@public/api/success-otp'),
        headers: {'mauthapi': apiKey.trim(), 'Accept': 'application/json'},
      );
      return jsonDecode(res.body);
    } catch (e) { return null; }
  }

  // ==========================================
  // API UNTUK BACKEND VERCEL (LAMIX, NEXOR, ADMIN)
  // ==========================================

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

  static Future<List<dynamic>?> getUsers(String adminSecret) async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/admin/users?adminSecret=$adminSecret'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['users'];
      }
    } catch (e) { return null; }
    return null;
  }

  static Future<bool> sendBroadcast(String adminSecret, String message) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/admin/broadcast'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'adminSecret': adminSecret, 'message': message}),
      );
      return res.statusCode == 200;
    } catch (e) { return false; }
  }
}
