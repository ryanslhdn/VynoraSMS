import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/otp_log.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';

class AppState extends ChangeNotifier {
  // =============== AUTH & ADMIN ===============
  String username = '';
  String token = '';
  bool isLoggedIn = false;
  bool isAdmin = false;

  // =============== STATE UNTUK STANDALONE (ZEBRA/MK/STEX) ===============
  String selectedStandaloneServer = 'ZebraSMS';
  bool useCustomApi = false;
  String customZebraKey = '';
  String customMkKey = '';
  String customStexKey = '';
  
  List<Map<String, dynamic>> platforms = [];
  String selectedPlatform = '';
  String selectedRange = '';
  List<Map<String, dynamic>> mkRanges = [];
  String selectedMkRange = '';
  bool isMkLoading = false;
  String mkError = '';
  List<Map<String, dynamic>> stexRanges = [];
  String selectedStexPlatform = '';
  String selectedStexRange = '';
  bool isStexLoading = false;
  String stexError = '';

  // =============== STATE UNTUK BACKEND (LAMIX/NEXOR) ===============
  String selectedBackendServer = 'Lamix';
  List<Map<String, dynamic>> backendActiveNumbers = []; // Dari Backend
  List<String> notifications = [];

  // =============== STATE GABUNGAN ===============
  List<Map<String, dynamic>> standaloneActiveNumbers = []; // Dari API Lokal
  List<OtpLog> liveLogs = [];
  bool isLoading = false;
  int tick = 0;

  Timer? _pollingTimer;
  Timer? _tickerTimer;

  AppState() {
    _loadSettings();
    _startTicker();
  }

  // =============== INIT & TICKER ===============
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Load Auth
    username = prefs.getString('username') ?? '';
    token = prefs.getString('token') ?? '';
    isLoggedIn = token.isNotEmpty;
    isAdmin = prefs.getBool('isAdmin') ?? false;

    // Load Standalone Configs
    useCustomApi = prefs.getBool('useCustomApi') ?? false;
    customZebraKey = prefs.getString('customZebraKey') ?? '';
    customMkKey = prefs.getString('customMkKey') ?? '';
    customStexKey = prefs.getString('customStexKey') ?? '';
    
    selectedPlatform = prefs.getString('selectedPlatform') ?? '';
    selectedRange = prefs.getString('selectedRange') ?? '';
    selectedMkRange = prefs.getString('selectedMkRange') ?? '';
    selectedStexPlatform = prefs.getString('selectedStexPlatform') ?? '';
    selectedStexRange = prefs.getString('selectedStexRange') ?? '';

    // Load Active Numbers
    final activeJson = prefs.getString('standaloneActiveNumbers');
    if (activeJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(activeJson);
        standaloneActiveNumbers = decoded.map((e) => Map<String, dynamic>.from(e)).toList();
      } catch (e) { standaloneActiveNumbers = []; }
    }

    final logsJson = prefs.getString('liveLogs');
    if (logsJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(logsJson);
        liveLogs = decoded.map((e) => OtpLog.fromJson(e)).toList();
      } catch (e) { liveLogs = []; }
    }

    notifyListeners();

    if (isLoggedIn) {
      _fetchNotifications();
      // Polling backend otomatis jika ada
      _startBackendPolling();
    }
    if (standaloneActiveNumbers.any((n) => n['status'] == 'pending')) {
      startStandalonePolling();
    }
  }

  Future<void> _saveSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('username', username);
    await prefs.setString('token', token);
    await prefs.setBool('isAdmin', isAdmin);
    await prefs.setBool('useCustomApi', useCustomApi);
    await prefs.setString('customZebraKey', customZebraKey);
    await prefs.setString('customMkKey', customMkKey);
    await prefs.setString('customStexKey', customStexKey);
    await prefs.setString('selectedPlatform', selectedPlatform);
    await prefs.setString('selectedRange', selectedRange);
    await prefs.setString('selectedMkRange', selectedMkRange);
    await prefs.setString('selectedStexPlatform', selectedStexPlatform);
    await prefs.setString('selectedStexRange', selectedStexRange);
    await prefs.setString('standaloneActiveNumbers', jsonEncode(standaloneActiveNumbers));
    await prefs.setString('liveLogs', jsonEncode(liveLogs.map((e) => e.toJson()).toList()));
  }

  void _startTicker() {
    _tickerTimer?.cancel();
    _tickerTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      tick++;
      bool needsUpdate = false;
      
      // Update standalone timer (Zebra/MK/Stex)
      for (int i = 0; i < standaloneActiveNumbers.length; i++) {
        final n = standaloneActiveNumbers[i];
        if (n['status'] == 'pending' && DateTime.parse(n['expiresAt']).isBefore(DateTime.now())) {
          standaloneActiveNumbers[i]['status'] = 'expired';
          needsUpdate = true;
        }
      }
      
      if (needsUpdate) {
        _saveSession();
        notifyListeners();
      }
    });
  }

  // =============== AUTH & ADMIN ===============
  Future<bool> login(String user) async {
    final res = await ApiService.login(user);
    if (res != null && res['token'] != null) {
      username = res['username'];
      token = res['token'];
      isAdmin = res['isAdmin'] ?? false;
      isLoggedIn = true;
      
      await _saveSession();
      notifyListeners();
      
      _fetchNotifications();
      _startBackendPolling();
      return true;
    }
    return false;
  }

  void logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    isLoggedIn = false;
    isAdmin = false;
    username = '';
    token = '';
    backendActiveNumbers.clear();
    standaloneActiveNumbers.clear();
    notifyListeners();
  }

  Future<void> _fetchNotifications() async {
    final notifs = await ApiService.getNotifications();
    if (notifs != null) {
      notifications = notifs.map((n) => n['message'].toString()).toList();
      notifyListeners();
    }
  }

  Future<bool> sendBroadcast(String msg) async {
    if (!isAdmin) return false;
    // Secret ini harus sama dengan yang ada di Vercel Environment Variables
    const adminSecret = 'VYNORA_ADMIN_2026'; 
    return await ApiService.sendBroadcast(adminSecret, msg);
  }

  // =============== SWITCHING SERVERS ===============
  void switchServer(String server) {
    if (['ZebraSMS', 'MKNetwork', 'StexSMS'].contains(server)) {
      selectedStandaloneServer = server;
    } else {
      selectedBackendServer = server;
    }
    notifyListeners();
  }

  // =============== GET NUMBER (HYBRID) ===============
  Future<void> getNumber(String customRange) async {
    isLoading = true;
    notifyListeners();

    // 1. Jika Server Backend (Lamix / Nexor)
    if (['Lamix', 'Nexor'].contains(selectedBackendServer)) {
      final res = await ApiService.getNumber(token, selectedBackendServer.toLowerCase());
      if (res != null && res['number'] != null) {
        backendActiveNumbers.insert(0, {
          'number': res['number'],
          'status': 'pending',
          'otp': '',
          'fullSms': '',
          'server': selectedBackendServer,
        });
        Clipboard.setData(ClipboardData(text: res['number']));
      }
    } 
    // 2. Jika Server Standalone (Zebra / MK / Stex)
    else {
      await _requestStandaloneNumber(customRange);
    }

    isLoading = false;
    notifyListeners();
    _saveSession();
  }

  Future<void> _requestStandaloneNumber(String customRange) async {
    String apiKey = activeApiKey;
    String rangeToUse;

    if (selectedStandaloneServer == 'ZebraSMS') {
      rangeToUse = customRange.isNotEmpty ? customRange : selectedRange;
      if (rangeToUse.isEmpty) return;
      
      final res = await ApiService.requestZebraNumber(apiKey, rangeToUse);
      if (res != null && res['meta'] != null && res['meta']['code'] == 0) {
        final row = res['data']['rows'][0];
        standaloneActiveNumbers.insert(0, {
          'number': row['number'],
          'range': rangeToUse,
          'status': 'pending',
          'otp': '',
          'fullSms': '',
          'expiresAt': DateTime.now().add(const Duration(minutes: 20)).toIso8601String(),
        });
        Clipboard.setData(ClipboardData(text: row['number']));
        startStandalonePolling();
      }
    } 
    else if (selectedStandaloneServer == 'MKNetwork') {
      rangeToUse = customRange.isNotEmpty ? customRange : selectedMkRange;
      if (rangeToUse.isEmpty) return;

      final res = await ApiService.requestMkNumber(apiKey, rangeToUse);
      if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
        final data = res['data'];
        standaloneActiveNumbers.insert(0, {
          'number': data['number'],
          'range': rangeToUse,
          'status': 'pending',
          'otp': '',
          'fullSms': '',
          'requestId': data['request_id'],
          'expiresAt': DateTime.now().add(Duration(seconds: data['seconds_remaining'] ?? 900)).toIso8601String(),
        });
        Clipboard.setData(ClipboardData(text: data['number']));
        startStandalonePolling();
      }
    } 
    else if (selectedStandaloneServer == 'StexSMS') {
      rangeToUse = customRange.isNotEmpty ? customRange : selectedStexRange.replaceAll('XXX', '');
      if (rangeToUse.isEmpty) return;

      final res = await ApiService.requestStexNumber(apiKey, rangeToUse);
      if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
        final data = res['data'];
        standaloneActiveNumbers.insert(0, {
          'number': data['full_number'],
          'range': rangeToUse,
          'status': 'pending',
          'otp': '',
          'fullSms': '',
          'expiresAt': DateTime.now().add(const Duration(minutes: 20)).toIso8601String(),
        });
        Clipboard.setData(ClipboardData(text: data['full_number']));
        startStandalonePolling();
      }
    }
  }

  // =============== POLLING BACKEND (LAMIX & NEXOR) ===============
  void _startBackendPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (!isLoggedIn) return;
      
      final results = await ApiService.checkOtp(token);
      if (results != null) {
        for (var res in results) {
          final number = res['number'];
          final idx = backendActiveNumbers.indexWhere((e) => e['number'] == number);
          
          if (idx != -1) {
            backendActiveNumbers[idx]['status'] = res['status'];
            if (res['status'] == 'success' && res['otp'] != null) {
              final otp = res['otp'].toString();
              backendActiveNumbers[idx]['otp'] = otp;
              backendActiveNumbers[idx]['fullSms'] = res['fullSms'];
              
              // Cek duplikasi log
              if (!liveLogs.any((l) => l.number == number && l.pureOtp == otp)) {
                liveLogs.insert(0, OtpLog(
                  number: number,
                  pureOtp: otp,
                  fullSms: res['fullSms'] ?? '',
                  server: selectedBackendServer,
                  time: DateTime.now().toString().substring(11, 19),
                ));
                Clipboard.setData(ClipboardData(text: otp));
              }
            }
          }
        }
        notifyListeners();
        _saveSession();
      }
    });
  }

  // =============== POLLING STANDALONE (ZEBRA, MK, STEX) ===============
  void startStandalonePolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
      bool hasPending = false;
      String apiKey = activeApiKey;

      // 1. Zebra
      final zebraPending = standaloneActiveNumbers.where((n) => n['status'] == 'pending' && n.containsKey('range') && n['range'].toString().startsWith('225')).toList();
      // Catatan: Filter range bisa disesuaikan, ini hanya contoh.
      if (zebraPending.isNotEmpty) {
        hasPending = true;
        final res = await ApiService.checkZebraUpdates(apiKey);
        if (res != null && res['data'] != null && res['data']['rows'] != null) {
          final rows = res['data']['rows'] as List;
          for (var row in rows) {
            final idx = standaloneActiveNumbers.indexWhere((n) => n['number'] == row['number'] && n['status'] == 'pending');
            if (idx != -1) {
              final otp = _extractOtp(row['message']);
              standaloneActiveNumbers[idx]['status'] = 'success';
              standaloneActiveNumbers[idx]['otp'] = otp;
              standaloneActiveNumbers[idx]['fullSms'] = row['message'];
              _addLiveLog(row['number'], otp, row['message'], 'ZebraSMS');
              Clipboard.setData(ClipboardData(text: otp));
            }
          }
        }
      }

      // 2. MK Network
      final mkPending = standaloneActiveNumbers.where((n) => n['status'] == 'pending' && n.containsKey('requestId')).toList();
      if (mkPending.isNotEmpty) {
        hasPending = true;
        final ids = mkPending.map((e) => e['requestId'] as int).toList();
        final res = await ApiService.checkMkStatus(apiKey, ids);
        if (res != null && res['data'] != null && res['data']['results'] != null) {
          final results = res['data']['results'] as List;
          for (var r in results) {
            if (r['status'] == 'success' || r['status'] == 'multiple') {
              final idx = standaloneActiveNumbers.indexWhere((n) => n['requestId'] == r['request_id'] && n['status'] == 'pending');
              if (idx != -1) {
                final otp = _extractOtp(r['full_sms'] ?? '');
                standaloneActiveNumbers[idx]['status'] = 'success';
                standaloneActiveNumbers[idx]['otp'] = otp;
                standaloneActiveNumbers[idx]['fullSms'] = r['full_sms'] ?? '';
                _addLiveLog(r['number'], otp, r['full_sms'] ?? '', 'MKNetwork');
                Clipboard.setData(ClipboardData(text: otp));
              }
            }
          }
        }
      }

      // 3. StexSMS
      final stexPending = standaloneActiveNumbers.where((n) => n['status'] == 'pending' && n.containsKey('range') && n['range'].toString().contains('XXX')).toList();
      if (stexPending.isNotEmpty) {
        hasPending = true;
        final res = await ApiService.checkStexOtp(apiKey);
        if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
          final otps = res['data']['otps'] as List;
          for (var o in otps) {
            final num = o['number']?.toString();
            final cleanNum = num != null && !num.startsWith('+') ? '+$num' : num;
            final idx = standaloneActiveNumbers.indexWhere((n) => (n['number'] == cleanNum || n['number'] == num) && n['status'] == 'pending');
            if (idx != -1) {
              final msg = o['message'] ?? '';
              final otp = _extractOtp(msg);
              standaloneActiveNumbers[idx]['status'] = 'success';
              standaloneActiveNumbers[idx]['otp'] = otp;
              standaloneActiveNumbers[idx]['fullSms'] = msg;
              _addLiveLog(num!, otp, msg, 'StexSMS');
              Clipboard.setData(ClipboardData(text: otp));
            }
          }
        }
      }

      if (!hasPending) timer.cancel();
      else {
        notifyListeners();
        _saveSession();
      }
    });
  }

  // =============== HELPERS ===============
  String _extractOtp(String msg) {
    final match = RegExp(r'\b\d{4,8}\b').firstMatch(msg);
    return match != null ? match.group(0)! : msg;
  }

  void _addLiveLog(String number, String otp, String fullMsg, String server) {
    if (liveLogs.isNotEmpty && liveLogs[0].pureOtp == otp && liveLogs[0].server == server) return;
    liveLogs.insert(0, OtpLog(number: number, pureOtp: otp, fullSms: fullMsg, server: server, time: DateTime.now().toString().substring(11, 19)));
  }

  void deleteActiveNumber(String id, bool isStandalone) {
    if (isStandalone) {
      standaloneActiveNumbers.removeWhere((e) => e['number'] == id);
    } else {
      backendActiveNumbers.removeWhere((e) => e['number'] == id);
    }
    notifyListeners();
    _saveSession();
  }

  void clearLogs() {
    liveLogs.clear();
    notifyListeners();
    _saveSession();
  }

  // =============== API KEY SETTINGS (STANDALONE) ===============
  String get activeApiKey {
    if (selectedStandaloneServer == 'ZebraSMS') {
      return (useCustomApi && customZebraKey.isNotEmpty) ? customZebraKey.trim() : AppConstants.defaultZebraApiKey;
    }
    if (selectedStandaloneServer == 'MKNetwork') {
      return (useCustomApi && customMkKey.isNotEmpty) ? customMkKey.trim() : AppConstants.defaultMkApiKey;
    }
    if (selectedStandaloneServer == 'StexSMS') {
      return (useCustomApi && customStexKey.isNotEmpty) ? customStexKey.trim() : AppConstants.defaultStexApiKey;
    }
    return '';
  }

  void updateApiSettings(bool isCustom, String zebraKey, String mkKey, String stexKey) async {
    useCustomApi = isCustom;
    customZebraKey = zebraKey;
    customMkKey = mkKey;
    customStexKey = stexKey;
    await _saveSession();
    notifyListeners();
    fetchStandalonePlatforms(); // Refresh data dengan API baru
  }

  // Fetch data Zebra/MK/Stex (sama seperti sebelumnya, hanya dipindah ke sini)
  Future<void> fetchStandalonePlatforms() async {
    if (selectedStandaloneServer == 'ZebraSMS') {
      final res = await ApiService.getZebraLiveAccess(activeApiKey);
      if (res != null && res['meta'] != null && res['meta']['code'] == 0) {
        platforms = List<Map<String, dynamic>>.from(res['data']['rows']);
      } else {
        platforms.clear();
      }
    } else if (selectedStandaloneServer == 'MKNetwork') {
      isMkLoading = true; notifyListeners();
      final res = await ApiService.getMkAccessList(activeApiKey);
      isMkLoading = false;
      if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
        // ... logika parsing MK ...
      }
    } else if (selectedStandaloneServer == 'StexSMS') {
      isStexLoading = true; notifyListeners();
      final res = await ApiService.getStexLiveAccess(activeApiKey);
      isStexLoading = false;
      if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
        // ... logika parsing Stex ...
      }
    }
    notifyListeners();
  }

  void setZebraPlatform(String platform) { /* ... */ }
  void setZebraRange(String range) { /* ... */ }
  void setMkRange(String range) { /* ... */ }
  void setStexPlatform(String platform, String range) { /* ... */ }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _tickerTimer?.cancel();
    super.dispose();
  }
}
