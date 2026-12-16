import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

class ApiService {
  static const Duration _timeout = Duration(seconds: 15);

  // === BACKEND VERCEL ===
  static Future<Map<String, dynamic>?> login(String username, String password) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      ).timeout(_timeout);

      if (res.statusCode == 200) return jsonDecode(res.body);

      try {
        final body = jsonDecode(res.body);
        if (body is Map && body['error'] != null) {
          return {'error': body['error'].toString()};
        }
      } catch (_) {}

      if (res.statusCode == 401) return {'error': 'Incorrect username or password'};
      if (res.statusCode == 403) return {'error': 'Account suspended'};
      if (res.statusCode == 400) return {'error': 'Invalid input'};
      return {'error': 'Server error (HTTP ${res.statusCode})'};
    } catch (e) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> register(String username, String password) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      ).timeout(_timeout);

      if (res.statusCode == 200) return jsonDecode(res.body);

      try {
        final body = jsonDecode(res.body);
        if (body is Map && body['error'] != null) {
          return {'error': body['error'].toString()};
        }
      } catch (_) {}

      if (res.statusCode == 409) return {'error': 'Username is already taken'};
      if (res.statusCode == 400) return {'error': 'Invalid input'};
      return {'error': 'Server error (HTTP ${res.statusCode})'};
    } catch (e) {
      return null;
    }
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
    } catch (e) {
      return null;
    }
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
    } catch (e) {
      return null;
    }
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
    } catch (e) {
      return false;
    }
  }

  static Future<List<dynamic>?> getNotifications() async {
    try {
      final res = await http.get(
        Uri.parse('${AppConstants.backendUrl}/notifications'),
      ).timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(res.body)['notifications'];
    } catch (e) {
      return null;
    }
    return null;
  }

  // === ADMIN ===
  static Future<List<dynamic>?> getUsers() async {
    try {
      final res = await http.get(
        Uri.parse('${AppConstants.backendUrl}/admin/users?adminSecret=${AppConstants.adminSecret}'),
        headers: {
          'Accept': 'application/json',
          'x-admin-secret': AppConstants.adminSecret,
        },
      ).timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(res.body)['users'];
    } catch (e) {
      return null;
    }
    return null;
  }

  static Future<String?> deleteUser(String username) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/admin/delete-user'),
        headers: {
          'Content-Type': 'application/json',
          'x-admin-secret': AppConstants.adminSecret,
        },
        body: jsonEncode({'adminSecret': AppConstants.adminSecret, 'username': username}),
      ).timeout(_timeout);

      if (res.statusCode == 200) {
        final msg = jsonDecode(res.body)['message'] ?? 'User deleted';
        return 'SUCCESS: $msg';
      }
      try {
        final err = jsonDecode(res.body)['error'] ?? 'Failed to delete user';
        return 'ERROR: $err';
      } catch (_) {
        return 'ERROR: Server error (${res.statusCode})';
      }
    } catch (e) {
      return 'ERROR: Network Error';
    }
  }

  static Future<bool> sendBroadcast(String message) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/admin/broadcast'),
        headers: {
          'Content-Type': 'application/json',
          'x-admin-secret': AppConstants.adminSecret,
        },
        body: jsonEncode({'adminSecret': AppConstants.adminSecret, 'message': message}),
      ).timeout(_timeout);
      return res.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<String?> adminSync(String type) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/admin/sync'),
        headers: {
          'Content-Type': 'application/json',
          'x-admin-secret': AppConstants.adminSecret,
        },
        body: jsonEncode({'adminSecret': AppConstants.adminSecret, 'type': type}),
      ).timeout(_timeout);

      if (res.statusCode == 200) {
        final msg = jsonDecode(res.body)['message'] ?? 'Sync completed';
        return 'SUCCESS: $msg';
      }
      try {
        final err = jsonDecode(res.body)['error'] ?? 'Sync failed';
        return 'ERROR: $err';
      } catch (_) {
        return 'ERROR: Server error (${res.statusCode})';
      }
    } catch (e) {
      return 'ERROR: Timeout / Network Error';
    }
  }

  static Future<String?> adminClear(String type) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendUrl}/admin/clear'),
        headers: {
          'Content-Type': 'application/json',
          'x-admin-secret': AppConstants.adminSecret,
        },
        body: jsonEncode({'adminSecret': AppConstants.adminSecret, 'type': type}),
      ).timeout(_timeout);

      if (res.statusCode == 200) {
        final msg = jsonDecode(res.body)['message'] ?? 'Pool cleared';
        return 'SUCCESS: $msg';
      }
      try {
        final err = jsonDecode(res.body)['error'] ?? 'Failed to clear pool';
        return 'ERROR: $err';
      } catch (_) {
        return 'ERROR: Server error (${res.statusCode})';
      }
    } catch (e) {
      return 'ERROR: Connection timeout. Try again.';
    }
  }

  // === STANDALONE ZEBRA ===
  static Future<Map<String, dynamic>?> getZebraLiveAccess(String apiKey) async {
    try {
      final res = await http.get(
        Uri.parse('https://api.zebrasms.com/api/v1/publicapi/liveaccess'),
        headers: {'MAuth': apiKey},
      ).timeout(_timeout);
      return jsonDecode(res.body);
    } catch (e) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> requestZebraNumber(String apiKey, String range) async {
    try {
      final res = await http.post(
        Uri.parse('https://api.zebrasms.com/api/v1/publicapi/getnum'),
        headers: {'MAuth': apiKey, 'Content-Type': 'application/json'},
        body: jsonEncode({'range': range}),
      ).timeout(_timeout);
      return jsonDecode(res.body);
    } catch (e) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> checkZebraUpdates(String apiKey) async {
    try {
      final res = await http.get(
        Uri.parse('https://api.zebrasms.com/api/v1/publicapi/getupdate'),
        headers: {'MAuth': apiKey},
      ).timeout(_timeout);
      return jsonDecode(res.body);
    } catch (e) {
      return null;
    }
  }

  // === STANDALONE MK ===
  static Future<Map<String, dynamic>?> getMkAccessList(String apiKey) async {
    try {
      final res = await http.get(
        Uri.parse('https://v1mknetwork.com/api/v3/public/access_list'),
        headers: {'mknetwork-key': apiKey.trim(), 'Accept': 'application/json'},
      ).timeout(_timeout);
      return jsonDecode(res.body);
    } catch (e) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> requestMkNumber(String apiKey, String range) async {
    try {
      final res = await http.post(
        Uri.parse('https://v1mknetwork.com/api/v3/public/getnum/number'),
        headers: {'mknetwork-key': apiKey.trim(), 'Content-Type': 'application/json'},
        body: jsonEncode({'range': range}),
      ).timeout(_timeout);
      return jsonDecode(res.body);
    } catch (e) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> checkMkStatus(String apiKey, List<int> requestIds) async {
    try {
      final res = await http.post(
        Uri.parse('https://v1mknetwork.com/api/v3/public/check/status'),
        headers: {'mknetwork-key': apiKey.trim(), 'Content-Type': 'application/json'},
        body: jsonEncode({'request_ids': requestIds}),
      ).timeout(_timeout);
      return jsonDecode(res.body);
    } catch (e) {
      return null;
    }
  }

  // === STANDALONE STEX ===
  static Future<Map<String, dynamic>?> getStexLiveAccess(String apiKey) async {
    try {
      final res = await http.get(
        Uri.parse('${AppConstants.stexBaseUrl}/liveaccess'),
        headers: {'mauthapi': apiKey.trim(), 'Accept': 'application/json'},
      ).timeout(_timeout);
      return jsonDecode(res.body);
    } catch (e) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> requestStexNumber(String apiKey, String range) async {
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.stexBaseUrl}/getnum'),
        headers: {'mauthapi': apiKey.trim(), 'Content-Type': 'application/json'},
        body: jsonEncode({'rid': range}),
      ).timeout(_timeout);
      return jsonDecode(res.body);
    } catch (e) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> checkStexOtp(String apiKey) async {
    try {
      final res = await http.get(
        Uri.parse('${AppConstants.stexBaseUrl}/success-otp'),
        headers: {'mauthapi': apiKey.trim(), 'Accept': 'application/json'},
      ).timeout(_timeout);
      return jsonDecode(res.body);
    } catch (e) {
      return null;
    }
  }
}
