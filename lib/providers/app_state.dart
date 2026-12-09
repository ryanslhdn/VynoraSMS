import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/otp_log.dart';
import '../models/lamix_number.dart';
import '../models/active_number.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';

class AppState extends ChangeNotifier {
  String selectedServer = 'ZebraSMS';
  bool useCustomApi = false;
  String customApiKey = '';
  
  bool isLoading = false;
  List<OtpLog> liveLogs = [];

  List<ActiveNumber> activeNumbers = [];
  int tick = 0;

  List<Map<String, dynamic>> platforms = [];
  String selectedPlatform = '';
  String selectedRange = '';

  List<Map<String, dynamic>> mkRanges = [];
  String selectedMkRange = '';
  bool isMkLoading = false;
  String mkError = '';

  String lamixToken = '';
  String lamixNumber = '';
  bool isLamixMonitoring = false;
  String currentLamixOtp = 'Waiting for SMS...';
  String currentLamixFullSms = '';
  final Set<String> _lamixSeenMsg = {};
  String lamixError = '';

  List<LamixNumber> lamixPool = [];
  bool isLamixImporting = false;
  String lamixImportError = '';
  int lamixImportProgress = 0;
  String lamixFilterCountry = '';

  Timer? _pollingTimer;
  Timer? _tickerTimer;
  Timer? _lamixPollingTimer;

  AppState() {
    _loadSettings();
    _startTicker();
  }

  void _startTicker() {
    _tickerTimer?.cancel();
    _tickerTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      tick++;
      bool needsUpdate = false;
      for (int i = 0; i < activeNumbers.length; i++) {
        final n = activeNumbers[i];
        if (n.status == 'pending' && n.timeLeft == Duration.zero) {
          activeNumbers[i] = n.copyWith(status: 'expired');
          needsUpdate = true;
        }
      }
      if (needsUpdate) _saveSession();
      notifyListeners();
    });
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    selectedServer = prefs.getString('server') ?? 'ZebraSMS';
    useCustomApi = prefs.getBool('useCustomApi') ?? false;
    customApiKey = prefs.getString('customApiKey') ?? '';

    lamixToken = prefs.getString('lamixToken') ?? '';
    lamixNumber = prefs.getString('lamixNumber') ?? '';
    isLamixMonitoring = prefs.getBool('isLamixMonitoring') ?? false;
    currentLamixOtp = prefs.getString('lamixOtp') ?? 'Waiting for SMS...';
    currentLamixFullSms = prefs.getString('lamixFullSms') ?? '';

    final poolJson = prefs.getString('lamixPool');
    if (poolJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(poolJson);
        lamixPool = decoded.map((e) => LamixNumber.fromJson(e)).toList();
      } catch (e) { lamixPool = []; }
    }

    final activeJson = prefs.getString('activeNumbers');
    if (activeJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(activeJson);
        activeNumbers = decoded.map((e) => ActiveNumber.fromJson(e)).toList();
        for (int i = 0; i < activeNumbers.length; i++) {
          if (activeNumbers[i].status == 'pending' && activeNumbers[i].timeLeft == Duration.zero) {
            activeNumbers[i] = activeNumbers[i].copyWith(status: 'expired');
          }
        }
      } catch (e) { activeNumbers = []; }
    }

    selectedPlatform = prefs.getString('selectedPlatform') ?? '';
    selectedRange = prefs.getString('selectedRange') ?? '';
    selectedMkRange = prefs.getString('selectedMkRange') ?? '';
    
    final logsJson = prefs.getString('liveLogs');
    if (logsJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(logsJson);
        liveLogs = decoded.map((e) => OtpLog.fromJson(e)).toList();
      } catch (e) { liveLogs = []; }
    }

    notifyListeners();
    await fetchPlatforms();
    
    if (selectedServer == 'LamixSMS' && isLamixMonitoring && lamixNumber.isNotEmpty) {
      _resumeLamix();
    } else if (selectedServer != 'LamixSMS') {
      if (activeNumbers.any((n) => n.server == selectedServer && n.status == 'pending')) {
        startPolling();
      }
    }
  }

  Future<void> _saveSession() async {
    final prefs = await SharedPreferences.getInstance();
    final activeJson = jsonEncode(activeNumbers.map((e) => e.toJson()).toList());
    await prefs.setString('activeNumbers', activeJson);
    
    await prefs.setString('lamixNumber', lamixNumber);
    await prefs.setBool('isLamixMonitoring', isLamixMonitoring);
    await prefs.setString('lamixOtp', currentLamixOtp);
    await prefs.setString('lamixFullSms', currentLamixFullSms);
    
    final logsJson = jsonEncode(liveLogs.map((e) => e.toJson()).toList());
    await prefs.setString('liveLogs', logsJson);
    final poolJson = jsonEncode(lamixPool.map((e) => e.toJson()).toList());
    await prefs.setString('lamixPool', poolJson);
  }

  void updateSettings(String server, bool isCustom, String apiKey) async {
    selectedServer = server;
    useCustomApi = isCustom;
    customApiKey = apiKey;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server', server);
    await prefs.setBool('useCustomApi', isCustom);
    await prefs.setString('customApiKey', apiKey);
    notifyListeners();
    fetchPlatforms();
    
    if (server != 'LamixSMS' && activeNumbers.any((n) => n.server == server && n.status == 'pending')) {
      startPolling();
    }
  }

  String get activeApiKey {
    if (useCustomApi && customApiKey.isNotEmpty) return customApiKey.trim();
    return selectedServer == 'ZebraSMS' ? AppConstants.defaultZebraApiKey : AppConstants.defaultMkApiKey;
  }

  String get lamixApiKey {
    if (lamixToken.isNotEmpty) return lamixToken.trim();
    return AppConstants.defaultLamixApiKey;
  }

  bool get usingDefaultLamix => lamixToken.trim().isEmpty;

  void updateLamixToken(String token) async {
    lamixToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lamixToken', token);
    notifyListeners();
  }

  // =============== ZEBRA / MK REQUEST ===============
  void requestNumber(String customRange) async {
    if (selectedServer == 'LamixSMS') return;
    isLoading = true;
    notifyListeners();

    String rangeToUse;
    if (customRange.isNotEmpty) rangeToUse = customRange;
    else if (selectedServer == 'ZebraSMS' && selectedRange.isNotEmpty) rangeToUse = selectedRange;
    else if (selectedServer == 'MKNetwork' && selectedMkRange.isNotEmpty) rangeToUse = selectedMkRange;
    else rangeToUse = '';

    if (rangeToUse.isEmpty) {
      isLoading = false; notifyListeners();
      return;
    }

    if (selectedServer == 'ZebraSMS') {
      final res = await ApiService.requestZebraNumber(activeApiKey, rangeToUse);
      if (res != null && res['meta'] != null && res['meta']['code'] == 0) {
        final row = res['data']['rows'][0];
        final number = row['number'];
        final expiresMs = row['expires_ms'] ?? (DateTime.now().millisecondsSinceEpoch + 20*60*1000);
        
        final newNum = ActiveNumber(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          server: 'ZebraSMS',
          number: number,
          range: rangeToUse,
          status: 'pending',
          expiresAt: DateTime.fromMillisecondsSinceEpoch(expiresMs),
        );
        activeNumbers.insert(0, newNum);
        Clipboard.setData(ClipboardData(text: number));
        startPolling();
      }
    } else {
      final res = await ApiService.requestMkNumber(activeApiKey, rangeToUse);
      if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
        final data = res['data'];
        final number = data['number'];
        final requestId = data['request_id'];
        final seconds = data['seconds_remaining'] ?? 900;
        
        final newNum = ActiveNumber(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          server: 'MKNetwork',
          number: number,
          range: rangeToUse,
          status: 'pending',
          expiresAt: DateTime.now().add(Duration(seconds: seconds)),
          requestId: requestId,
        );
        activeNumbers.insert(0, newNum);
        Clipboard.setData(ClipboardData(text: number));
        startPolling();
      }
    }
    
    isLoading = false; notifyListeners(); _saveSession();
  }

  void startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
      // Poll Zebra
      final zebraPending = activeNumbers.where((n) => n.server == 'ZebraSMS' && n.status == 'pending').toList();
      if (zebraPending.isNotEmpty) {
        final res = await ApiService.checkZebraUpdates(activeApiKey);
        if (res != null && res['data'] != null && res['data']['rows'] != null) {
          final rows = res['data']['rows'] as List;
          bool updated = false;
          for (var row in rows) {
            final num = row['number'];
            final idx = activeNumbers.indexWhere((n) => n.number == num && n.status == 'pending');
            if (idx != -1) {
              final otp = _extractOtp(row['message']);
              activeNumbers[idx] = activeNumbers[idx].copyWith(
                status: 'success',
                otp: otp,
                fullSms: row['message'],
              );
              _addLiveLog(num, otp, row['message'], 'ZebraSMS');
              Clipboard.setData(ClipboardData(text: otp));
              updated = true;
            }
          }
          if (updated) { notifyListeners(); _saveSession(); }
        }
      }

      // Poll MK
      final mkPending = activeNumbers.where((n) => n.server == 'MKNetwork' && n.status == 'pending' && n.requestId != null).toList();
      if (mkPending.isNotEmpty) {
        final ids = mkPending.map((e) => e.requestId!).toList();
        // SEKARANG MEMANGGIL DENGAN LIST INT
        final res = await ApiService.checkMkStatus(activeApiKey, ids);
        if (res != null && res['data'] != null && res['data']['results'] != null) {
          final results = res['data']['results'] as List;
          bool updated = false;
          for (var r in results) {
            if (r['status'] == 'success' || r['status'] == 'multiple') {
              final reqId = r['request_id'];
              final idx = activeNumbers.indexWhere((n) => n.requestId == reqId && n.status == 'pending');
              if (idx != -1) {
                final otp = _extractOtp(r['full_sms'] ?? '');
                activeNumbers[idx] = activeNumbers[idx].copyWith(
                  status: 'success',
                  otp: otp,
                  fullSms: r['full_sms'] ?? '',
                );
                _addLiveLog(r['number'], otp, r['full_sms'] ?? '', 'MKNetwork');
                Clipboard.setData(ClipboardData(text: otp));
                updated = true;
              }
            }
          }
          if (updated) { notifyListeners(); _saveSession(); }
        }
      }
      
      // Stop polling if no pending left for the selected server
      if (activeNumbers.where((n) => n.server == selectedServer && n.status == 'pending').isEmpty) {
        timer.cancel();
      }
    });
  }

  String _extractOtp(String msg) {
    final match = RegExp(r'\b\d{4,8}\b').firstMatch(msg);
    return match != null ? match.group(0)! : msg;
  }

  void _addLiveLog(String number, String otp, String fullMsg, String server) {
    liveLogs.insert(0, OtpLog(
      number: number,
      pureOtp: otp,
      fullSms: fullMsg,
      server: server,
      time: DateTime.now().toString().substring(11, 19),
    ));
  }

  void deleteActiveNumber(String id) {
    activeNumbers.removeWhere((e) => e.id == id);
    notifyListeners();
    _saveSession();
  }

  void clearActiveNumbers() {
    activeNumbers.removeWhere((e) => e.server == selectedServer);
    notifyListeners();
    _saveSession();
  }
  // =============== END ZEBRA / MK ===============

  // =============== LAMIX ===============
  void setLamixFilterCountry(String c) { lamixFilterCountry = c; notifyListeners(); }
  
  List<LamixNumber> getFilteredPool() => lamixPool.where((n) => lamixFilterCountry.isEmpty || n.country == lamixFilterCountry).toList();
  
  List<String> get allCountries { 
    final set = <String>{}; 
    for (var n in lamixPool) { 
      if (n.country.isNotEmpty && n.country != 'Unknown') set.add(n.country); 
    } 
    return set.toList()..sort(); 
  }
  
  List<LamixNumber> getRandomCandidates(int count) { 
    final f = getFilteredPool().where((n) => n.number != lamixNumber).toList(); 
    if (f.isEmpty) return []; 
    f.shuffle(Random()); 
    return f.take(count).toList(); 
  }

  void clearLamixPool() {
    lamixPool.clear();
    notifyListeners();
    _saveSession();
  }

  void deleteLamixNumber(String number) {
    lamixPool.removeWhere((e) => e.number == number);
    if (lamixNumber == number) {
      stopLamixMonitoring();
      currentLamixOtp = 'Waiting for SMS...';
      currentLamixFullSms = '';
      lamixNumber = '';
      notifyListeners();
    }
    notifyListeners();
    _saveSession();
  }

  Future<void> importLamixNumbers() async {
    if (lamixApiKey.isEmpty) {
      lamixImportError = 'No Lamix API available. Set token in Settings.';
      notifyListeners();
      return;
    }

    isLamixImporting = true;
    lamixImportError = '';
    lamixImportProgress = 0;
    notifyListeners();

    final rangesRes = await ApiService.getLamixRanges(lamixApiKey);
    final Map<String, String> rangeIdToName = {};
    final Map<String, String> rangeIdToPrefix = {};
    if (rangesRes != null && rangesRes['ranges'] is List) {
      for (var r in (rangesRes['ranges'] as List)) {
        final id = r['id']?.toString() ?? '';
        if (id.isNotEmpty) {
          rangeIdToName[id] = r['name']?.toString() ?? 'Unknown';
          rangeIdToPrefix[id] = r['prefix']?.toString() ?? '';
        }
      }
    }

    String? cursor;
    int totalFetched = 0;
    final existingNumbers = lamixPool.map((e) => e.number).toSet();
    int newCount = 0;

    while (true) {
      final res = await ApiService.getLamixNumbers(lamixApiKey, after: cursor, limit: 500);
      if (res == null) {
        lamixImportError = 'No response from server';
        break;
      }
      if (res['_error'] == true) {
        final code = res['_status_code'];
        if (code == 403) {
          lamixImportError = 'Extended API not enabled on your Lamix account.';
        } else if (code == 401) {
          lamixImportError = 'Invalid token. Please set your own token in Settings.';
        } else if (code == 429) {
          lamixImportError = 'Rate limit. Wait a moment then retry.';
        } else {
          lamixImportError = 'Error HTTP $code';
        }
        break;
      }

      final records = res['records'];
      if (records is! List || records.isEmpty) break;

      for (var rec in records) {
        final number = rec['number']?.toString().replaceAll(RegExp(r'[^0-9]'), '') ?? '';
        if (number.isEmpty) continue;
        totalFetched++;

        if (existingNumbers.contains(number)) continue;

        final rangeId = rec['rangeId']?.toString() ?? '';
        final rangeName = rec['range']?.toString() ?? rangeIdToName[rangeId] ?? 'Unknown';
        final prefix = rangeIdToPrefix[rangeId] ?? '';

        lamixPool.add(LamixNumber(
          number: number,
          country: rangeName,
          rangePrefix: prefix,
        ));
        existingNumbers.add(number);
        newCount++;
      }

      lamixImportProgress = totalFetched;
      notifyListeners();

      final nextCursor = res['nextCursor']?.toString();
      if (nextCursor == null || nextCursor.isEmpty) break;
      cursor = nextCursor;

      await Future.delayed(const Duration(milliseconds: 1100));
    }

    isLamixImporting = false;
    notifyListeners();
    await _saveSession();
  }

  void monitorLamixNumber(LamixNumber ln) async {
    _lamixPollingTimer?.cancel();
    lamixNumber = ln.number;
    lamixError = '';
    isLamixMonitoring = true;
    currentLamixOtp = 'Waiting for SMS...';
    currentLamixFullSms = '';
    _lamixSeenMsg.clear();
    ln.lastUsedAt = DateTime.now();
    notifyListeners(); _saveSession();

    final baseline = await ApiService.getLamixMessages(lamixApiKey, lamixNumber, limit: 10);
    if (baseline != null && baseline['records'] is List) {
      for (var rec in (baseline['records'] as List)) {
        _lamixSeenMsg.add('${rec['time']}|${rec['content']}');
      }
    }
    _lamixPollingTimer = Timer.periodic(const Duration(seconds: 4), (_) => _pollLamix());
  }

  void _resumeLamix() {
    isLamixMonitoring = true;
    _lamixSeenMsg.clear();
    notifyListeners();
    ApiService.getLamixMessages(lamixApiKey, lamixNumber, limit: 10).then((baseline) {
      if (baseline != null && baseline['records'] is List) {
        for (var rec in (baseline['records'] as List)) {
          _lamixSeenMsg.add('${rec['time']}|${rec['content']}');
        }
      }
    });
    _lamixPollingTimer?.cancel();
    _lamixPollingTimer = Timer.periodic(const Duration(seconds: 4), (_) => _pollLamix());
  }

  Future<void> _pollLamix() async {
    if (!isLamixMonitoring || lamixNumber.isEmpty) return;
    final res = await ApiService.getLamixMessages(lamixApiKey, lamixNumber, limit: 20);
    if (res == null || res['_error'] == true) return;
    if (res['records'] is List) {
      final records = res['records'] as List;
      for (var rec in records.reversed) {
        final recNum = rec['number']?.toString().replaceAll(RegExp(r'[^0-9]'), '');
        if (recNum != lamixNumber) continue;
        final key = '${rec['time']}|${rec['content']}';
        if (!_lamixSeenMsg.contains(key)) {
          _lamixSeenMsg.add(key);
          final otp = _extractOtp(rec['content'] ?? '');
          currentLamixOtp = otp;
          currentLamixFullSms = rec['content'] ?? '';
          _addLiveLog(lamixNumber, otp, rec['content'] ?? '', 'LamixSMS');
          Clipboard.setData(ClipboardData(text: otp));
          notifyListeners(); _saveSession();
        }
      }
    }
  }

  void stopLamixMonitoring() {
    _lamixPollingTimer?.cancel();
    isLamixMonitoring = false;
    notifyListeners(); _saveSession();
  }

  // =============== FETCH & SETTINGS ===============
  Future<void> fetchPlatforms() async {
    if (selectedServer == 'LamixSMS') { notifyListeners(); return; }
    
    if (selectedServer == 'ZebraSMS') {
      mkRanges.clear(); selectedMkRange = ''; mkError = ''; isMkLoading = false;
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
      } else {
        platforms.clear(); selectedPlatform = ''; selectedRange = '';
      }
    } else {
      platforms.clear(); selectedPlatform = ''; selectedRange = '';
      isMkLoading = true; mkError = ''; mkRanges.clear(); selectedMkRange = '';
      notifyListeners();

      final res = await ApiService.getMkAccessList(activeApiKey);
      isMkLoading = false;
      if (res == null) { mkError = 'No response'; notifyListeners(); return; }
      final metaCode = res['meta'] is Map ? res['meta']['code'] : null;
      if (metaCode != 200) {
        mkError = 'HTTP ${res['_status_code']} | code=$metaCode';
        notifyListeners(); return;
      }

      List<Map<String, dynamic>> parsedItems = [];
      if (res['data'] is Map && res['data']['items'] is List) {
        parsedItems = _toMapList(res['data']['items'] as List);
      } else if (res['data'] is List) {
        parsedItems = _toMapList(res['data'] as List);
      }
      if (parsedItems.isEmpty) { mkError = 'No items found'; notifyListeners(); return; }

      String? rangeField;
      for (final field in ['phone_range', 'range', 'prefix']) {
        if (parsedItems.any((item) => item[field] != null && item[field].toString().isNotEmpty)) {
          rangeField = field; break;
        }
      }
      if (rangeField == null) { mkError = 'No "range" field'; notifyListeners(); return; }
      if (rangeField != 'range') {
        for (var item in parsedItems) { item['range'] = item[rangeField]; }
      }
      mkRanges = parsedItems;
      final exists = mkRanges.any((r) => r['range'].toString() == selectedMkRange);
      if (!exists || selectedMkRange.isEmpty) selectedMkRange = mkRanges[0]['range'].toString();
      mkError = '';
    }
    notifyListeners();
  }

  List<Map<String, dynamic>> _toMapList(List list) =>
      list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

  void setZebraPlatform(String platform) {
    selectedPlatform = platform;
    final p = platforms.firstWhere((e) => e['sender'].toString() == platform, orElse: () => platforms.isNotEmpty ? platforms[0] : <String, dynamic>{});
    if (p.isNotEmpty) {
      final ranges = p['ranges'];
      selectedRange = (ranges is List && ranges.isNotEmpty) ? ranges[0].toString() : '';
    }
    notifyListeners(); _saveSession();
  }

  void setZebraRange(String range) { selectedRange = range; notifyListeners(); _saveSession(); }
  void setMkRange(String range) { selectedMkRange = range; notifyListeners(); _saveSession(); }
  void clearLogs() { liveLogs.clear(); notifyListeners(); _saveSession(); }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _tickerTimer?.cancel();
    _lamixPollingTimer?.cancel();
    super.dispose();
  }
}
