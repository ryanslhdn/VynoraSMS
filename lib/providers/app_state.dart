import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/otp_log.dart';
import '../models/active_number.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';

class AppState extends ChangeNotifier {
  // === AUTH STATE ===
  String username = '';
  String token = '';
  bool isLoggedIn = false;
  bool isAdmin = false;

  // === UI STATE ===
  String selectedServer = 'ZebraSMS'; // Default tab
  bool useCustomApi = false;
  String customZebraKey = '';
  String customMkKey = '';
  String customStexKey = '';

  List<String> notifications = [];
  bool isLoading = false;
  List<OtpLog> liveLogs = [];
  List<ActiveNumber> activeNumbers = [];
  
  // === SERVER DROPDOWN DATA ===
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

  // === TIMERS ===
  Timer? _pollingTimer;
  Timer? _tickerTimer;

  AppState() {
    _loadSettings();
    _startTicker();
  }

  void _startTicker() {
    _tickerTimer?.cancel();
    _tickerTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      bool needsUpdate = false;
      for (int i = 0; i < activeNumbers.length; i++) {
        final n = activeNumbers[i];
        // Timer expired logic (only for standalone servers)
        if (n.status == 'pending' && n.timeLeft == Duration.zero && !['Lamix', 'Nexor'].contains(n.server)) {
          activeNumbers[i] = n.copyWith(status: 'expired');
          needsUpdate = true;
        }
      }
      if (needsUpdate) {
        _saveSession();
        notifyListeners();
      } else if (activeNumbers.any((n) => n.status == 'pending' && !['Lamix', 'Nexor'].contains(n.server))) {
        // Only notify UI if there are pending standalone numbers to update timers
        notifyListeners();
      }
    });
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Load Auth
    username = prefs.getString('username') ?? '';
    token = prefs.getString('token') ?? '';
    isAdmin = prefs.getBool('isAdmin') ?? false;
    isLoggedIn = token.isNotEmpty;

    // Load Standalone Config
    useCustomApi = prefs.getBool('useCustomApi') ?? false;
    customZebraKey = prefs.getString('customZebraKey') ?? '';
    customMkKey = prefs.getString('customMkKey') ?? '';
    customStexKey = prefs.getString('customStexKey') ?? '';

    selectedPlatform = prefs.getString('selectedPlatform') ?? '';
    selectedRange = prefs.getString('selectedRange') ?? '';
    selectedMkRange = prefs.getString('selectedMkRange') ?? '';
    selectedStexPlatform = prefs.getString('selectedStexPlatform') ?? '';
    selectedStexRange = prefs.getString('selectedStexRange') ?? '';

    // Load Data
    final activeJson = prefs.getString('activeNumbers');
    if (activeJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(activeJson);
        activeNumbers = decoded.map((e) => ActiveNumber.fromJson(e)).toList();
      } catch (e) { activeNumbers = []; }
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
      startPolling();
      fetchPlatforms(); // Load standalone if active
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
    
    await prefs.setString('activeNumbers', jsonEncode(activeNumbers.map((e) => e.toJson()).toList()));
    await prefs.setString('liveLogs', jsonEncode(liveLogs.map((e) => e.toJson()).toList()));
  }

  // ==========================================
  // === AUTHENTICATION ===
  // ==========================================
  Future<bool> login(String user) async {
    isLoading = true; notifyListeners();
    final res = await ApiService.login(user);
    isLoading = false;
    
    if (res != null && res['token'] != null) {
      username = res['username'];
      token = res['token'];
      isAdmin = res['isAdmin'] ?? false;
      isLoggedIn = true;
      await _saveSession();
      notifyListeners();
      _fetchNotifications();
      startPolling();
      return true;
    }
    notifyListeners();
    return false;
  }

  void logout() async {
    final prefs = await SharedPreferences.getInstance();
    // Keep API Keys, clear auth and active numbers
    final savedZebra = customZebraKey;
    final savedMk = customMkKey;
    final savedStex = customStexKey;
    final savedUseCustom = useCustomApi;
    
    await prefs.clear();
    
    // Restore API settings
    useCustomApi = savedUseCustom;
    customZebraKey = savedZebra;
    customMkKey = savedMk;
    customStexKey = savedStex;
    
    isLoggedIn = false; isAdmin = false; username = ''; token = '';
    activeNumbers.clear(); liveLogs.clear(); notifications.clear();
    
    _pollingTimer?.cancel();
    notifyListeners();
    _saveSession();
  }

  Future<void> _fetchNotifications() async {
    final notifs = await ApiService.getNotifications();
    if (notifs != null) {
      notifications = notifs.map((n) => n['message'].toString()).toList();
      notifyListeners();
    }
  }

  // ==========================================
  // === ADMIN ACTIONS ===
  // ==========================================
  Future<String?> adminSync(String type, String apiKey) async {
    if (!isAdmin) return 'Not admin';
    return await ApiService.adminSync(type, apiKey);
  }

  Future<bool> adminClear(String type) async {
    if (!isAdmin) return false;
    return await ApiService.adminClear(type);
  }

  Future<bool> sendBroadcast(String msg) async {
    if (!isAdmin) return false;
    return await ApiService.sendBroadcast(msg);
  }

  // ==========================================
  // === SERVER & API CONFIG ===
  // ==========================================
  String get activeApiKey {
    if (selectedServer == 'ZebraSMS') return (useCustomApi && customZebraKey.isNotEmpty) ? customZebraKey.trim() : AppConstants.defaultZebraApiKey;
    if (selectedServer == 'MKNetwork') return (useCustomApi && customMkKey.isNotEmpty) ? customMkKey.trim() : AppConstants.defaultMkApiKey;
    if (selectedServer == 'StexSMS') return (useCustomApi && customStexKey.isNotEmpty) ? customStexKey.trim() : AppConstants.defaultStexApiKey;
    return '';
  }

  void updateApiSettings(bool isCustom, String zKey, String mKey, String sKey) async {
    useCustomApi = isCustom; customZebraKey = zKey; customMkKey = mKey; customStexKey = sKey;
    await _saveSession(); notifyListeners(); fetchPlatforms();
  }

  void switchServer(String server) async {
    selectedServer = server;
    notifyListeners();
    if (['ZebraSMS', 'MKNetwork', 'StexSMS'].contains(server)) {
      fetchPlatforms();
    }
  }

  Future<void> fetchPlatforms() async {
    if (selectedServer == 'Lamix' || selectedServer == 'Nexor') return; 
    
    if (selectedServer == 'ZebraSMS') {
      mkRanges.clear(); stexRanges.clear();
      final res = await ApiService.getZebraLiveAccess(activeApiKey);
      if (res != null && res['meta'] != null && res['meta']['code'] == 0) {
        platforms = List<Map<String, dynamic>>.from(res['data']['rows']);
        if (platforms.isNotEmpty) {
          final exists = platforms.any((p) => p['sender'].toString() == selectedPlatform);
          if (!exists || selectedPlatform.isEmpty) selectedPlatform = platforms[0]['sender'].toString();
          final p = platforms.firstWhere((e) => e['sender'].toString() == selectedPlatform);
          final r = p['ranges'];
          if (r is List && r.isNotEmpty) {
            final rangeExists = r.any((range) => range.toString() == selectedRange);
            if (!rangeExists || selectedRange.isEmpty) selectedRange = r[0].toString();
          } else selectedRange = '';
        }
      } else { platforms.clear(); selectedPlatform = ''; selectedRange = ''; }
    } 
    else if (selectedServer == 'MKNetwork') {
      platforms.clear(); stexRanges.clear();
      isMkLoading = true; mkError = ''; mkRanges.clear(); selectedMkRange = '';
      notifyListeners();

      final res = await ApiService.getMkAccessList(activeApiKey);
      isMkLoading = false;
      if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
        List<Map<String, dynamic>> parsed = [];
        if (res['data'] is Map && res['data']['items'] is List) parsed = List<Map<String, dynamic>>.from(res['data']['items']);
        for (var item in parsed) { if (item['phone_range'] != null) item['range'] = item['phone_range']; }
        mkRanges = parsed;
        if (mkRanges.isNotEmpty) selectedMkRange = mkRanges[0]['range'].toString();
      } else { mkError = 'Failed to load MK ranges'; }
    } 
    else if (selectedServer == 'StexSMS') {
      platforms.clear(); mkRanges.clear();
      isStexLoading = true; stexError = ''; stexRanges.clear(); selectedStexRange = ''; selectedStexPlatform = '';
      notifyListeners();

      final res = await ApiService.getStexLiveAccess(activeApiKey);
      isStexLoading = false;
      if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
        for (var srv in res['data']['services'] as List) {
          for (var r in srv['ranges'] as List) {
            stexRanges.add({'sid': srv['sid'].toString(), 'range': r.toString()});
          }
        }
        if (stexRanges.isNotEmpty) {
          selectedStexPlatform = stexRanges[0]['sid'];
          selectedStexRange = stexRanges[0]['range'];
        }
      } else { stexError = 'Failed to load Stex ranges'; }
    }
    notifyListeners();
  }

  // ==========================================
  // === GET NUMBER LOGIC ===
  // ==========================================
  Future<void> requestNumber(String customRange) async {
    isLoading = true;
    notifyListeners();

    if (selectedServer == 'Lamix' || selectedServer == 'Nexor') {
      // BACKEND FETCH
      final res = await ApiService.getBackendNumber(token, selectedServer.toLowerCase());
      if (res != null && res['number'] != null) {
        final newNum = ActiveNumber(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          server: selectedServer,
          number: res['number'],
          range: 'Auto Pool',
          status: 'pending',
          expiresAt: DateTime.now().add(const Duration(days: 365)), // Long expiry for backend
        );
        activeNumbers.insert(0, newNum);
        Clipboard.setData(ClipboardData(text: res['number']));
        startPolling();
      } else {
        // Error handling (e.g. pool empty)
      }
    } else {
      // STANDALONE FETCH
      String rangeToUse = customRange.isNotEmpty ? customRange : 
                          (selectedServer == 'ZebraSMS' ? selectedRange : 
                          (selectedServer == 'MKNetwork' ? selectedMkRange : selectedStexRange.replaceAll('XXX', '')));
      
      if (rangeToUse.isEmpty) { isLoading = false; notifyListeners(); return; }

      if (selectedServer == 'ZebraSMS') {
        final res = await ApiService.requestZebraNumber(activeApiKey, rangeToUse);
        if (res != null && res['meta'] != null && res['meta']['code'] == 0) {
          final row = res['data']['rows'][0];
          activeNumbers.insert(0, ActiveNumber(id: DateTime.now().millisecondsSinceEpoch.toString(), server: 'ZebraSMS', number: row['number'], range: rangeToUse, status: 'pending', expiresAt: DateTime.now().add(const Duration(minutes: 20))));
          Clipboard.setData(ClipboardData(text: row['number']));
          startPolling();
        }
      } else if (selectedServer == 'MKNetwork') {
        final res = await ApiService.requestMkNumber(activeApiKey, rangeToUse);
        if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
          final data = res['data'];
          activeNumbers.insert(0, ActiveNumber(id: DateTime.now().millisecondsSinceEpoch.toString(), server: 'MKNetwork', number: data['number'], range: rangeToUse, status: 'pending', expiresAt: DateTime.now().add(Duration(seconds: data['seconds_remaining'] ?? 900)), requestId: data['request_id']));
          Clipboard.setData(ClipboardData(text: data['number']));
          startPolling();
        }
      } else if (selectedServer == 'StexSMS') {
        final res = await ApiService.requestStexNumber(activeApiKey, rangeToUse);
        if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
          final data = res['data'];
          activeNumbers.insert(0, ActiveNumber(id: DateTime.now().millisecondsSinceEpoch.toString(), server: 'StexSMS', number: data['full_number'], range: rangeToUse, status: 'pending', expiresAt: DateTime.now().add(const Duration(minutes: 20))));
          Clipboard.setData(ClipboardData(text: data['full_number']));
          startPolling();
        }
      }
    }
    
    isLoading = false; notifyListeners(); _saveSession();
  }

  // ==========================================
  // === UNIFIED POLLING SYSTEM ===
  // ==========================================
  void startPolling() {
    if (!isLoggedIn && activeNumbers.isEmpty) return;
    
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
      bool hasPending = false;

      // 1. BACKEND POLLING (Lamix & Nexor)
      if (isLoggedIn) {
        final backendRes = await ApiService.checkBackendOtp(token);
        if (backendRes != null) {
          for (var r in backendRes) {
            final idx = activeNumbers.indexWhere((n) => n.number == r['number'] && n.status == 'pending');
            if (idx != -1) {
              hasPending = true;
              if (r['status'] == 'success' && r['otp'] != null) {
                final otp = r['otp'].toString();
                activeNumbers[idx] = activeNumbers[idx].copyWith(status: 'success', otp: otp, fullSms: r['fullSms'] ?? '');
                _addLiveLog(r['number'], otp, r['fullSms'] ?? '', activeNumbers[idx].server);
                Clipboard.setData(ClipboardData(text: otp));
              }
            }
          }
        }
      }

      // 2. STANDALONE POLLING (Zebra)
      final zebraPending = activeNumbers.where((n) => n.server == 'ZebraSMS' && n.status == 'pending').toList();
      if (zebraPending.isNotEmpty) {
        hasPending = true;
        final res = await ApiService.checkZebraUpdates(activeApiKey);
        if (res != null && res['data'] != null && res['data']['rows'] != null) {
          for (var row in res['data']['rows'] as List) {
            final idx = activeNumbers.indexWhere((n) => n.number == row['number'] && n.status == 'pending');
            if (idx != -1) {
              final otp = _extractOtp(row['message']);
              activeNumbers[idx] = activeNumbers[idx].copyWith(status: 'success', otp: otp, fullSms: row['message']);
              _addLiveLog(row['number'], otp, row['message'], 'ZebraSMS');
              Clipboard.setData(ClipboardData(text: otp));
            }
          }
        }
      }

      // 3. STANDALONE POLLING (MK)
      final mkPending = activeNumbers.where((n) => n.server == 'MKNetwork' && n.status == 'pending' && n.requestId != null).toList();
      if (mkPending.isNotEmpty) {
        hasPending = true;
        final ids = mkPending.map((e) => e.requestId!).toList();
        final res = await ApiService.checkMkStatus(activeApiKey, ids);
        if (res != null && res['data'] != null && res['data']['results'] != null) {
          for (var r in res['data']['results'] as List) {
            if (r['status'] == 'success' || r['status'] == 'multiple') {
              final idx = activeNumbers.indexWhere((n) => n.requestId == r['request_id'] && n.status == 'pending');
              if (idx != -1) {
                final otp = _extractOtp(r['full_sms'] ?? '');
                activeNumbers[idx] = activeNumbers[idx].copyWith(status: 'success', otp: otp, fullSms: r['full_sms'] ?? '');
                _addLiveLog(r['number'], otp, r['full_sms'] ?? '', 'MKNetwork');
                Clipboard.setData(ClipboardData(text: otp));
              }
            }
          }
        }
      }

      // 4. STANDALONE POLLING (Stex)
      final stexPending = activeNumbers.where((n) => n.server == 'StexSMS' && n.status == 'pending').toList();
      if (stexPending.isNotEmpty) {
        hasPending = true;
        final res = await ApiService.checkStexOtp(activeApiKey);
        if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
          for (var o in res['data']['otps'] as List) {
            final num = o['number']?.toString();
            final cleanNum = num != null && !num.startsWith('+') ? '+$num' : num;
            final idx = activeNumbers.indexWhere((n) => (n.number == cleanNum || n.number == num) && n.status == 'pending');
            if (idx != -1) {
              final msg = o['message'] ?? '';
              final otp = _extractOtp(msg);
              activeNumbers[idx] = activeNumbers[idx].copyWith(status: 'success', otp: otp, fullSms: msg);
              _addLiveLog(num!, otp, msg, 'StexSMS');
              Clipboard.setData(ClipboardData(text: otp));
            }
          }
        }
      }

      // Cek apakah masih ada yang pending
      final anyPending = activeNumbers.any((n) => n.status == 'pending');
      if (!anyPending) {
        timer.cancel();
      }
      
      notifyListeners();
      _saveSession();
    });
  }

  String _extractOtp(String msg) => RegExp(r'\b\d{4,8}\b').firstMatch(msg)?.group(0) ?? msg;

  void _addLiveLog(String number, String otp, String fullMsg, String server) {
    if (liveLogs.isNotEmpty && liveLogs[0].pureOtp == otp && liveLogs[0].server == server) return;
    liveLogs.insert(0, OtpLog(number: number, pureOtp: otp, fullSms: fullMsg, server: server, time: DateTime.now().toString().substring(11, 19)));
  }

  // ==========================================
  // === UTILITIES ===
  // ==========================================
  void deleteActiveNumber(String id) {
    activeNumbers.removeWhere((e) => e.id == id);
    notifyListeners(); _saveSession();
  }

  void clearActiveNumbers() {
    activeNumbers.removeWhere((e) => e.server == selectedServer);
    notifyListeners(); _saveSession();
  }

  void clearLogs() { liveLogs.clear(); notifyListeners(); _saveSession(); }

  void setZebraPlatform(String platform) {
    selectedPlatform = platform;
    final p = platforms.firstWhere((e) => e['sender'].toString() == platform, orElse: () => platforms.isNotEmpty ? platforms[0] : <String, dynamic>{});
    if (p.isNotEmpty) { final ranges = p['ranges']; selectedRange = (ranges is List && ranges.isNotEmpty) ? ranges[0].toString() : ''; }
    notifyListeners(); _saveSession();
  }

  void setZebraRange(String range) { selectedRange = range; notifyListeners(); _saveSession(); }
  void setMkRange(String range) { selectedMkRange = range; notifyListeners(); _saveSession(); }
  void setStexPlatform(String platform, String range) { selectedStexPlatform = platform; selectedStexRange = range; notifyListeners(); _saveSession(); }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _tickerTimer?.cancel();
    super.dispose();
  }
}
