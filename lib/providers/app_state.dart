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
  String customZebraKey = '';
  String customMkKey = '';
  String customStexKey = '';
  String customNexorKey = '';
  String lamixToken = '';
  
  bool isLoading = false;
  List<OtpLog> liveLogs = [];

  List<ActiveNumber> activeNumbers = [];
  int tick = 0;

  // FITUR BARU: Auto Delete
  bool autoDeleteUsed = false;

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

  List<Map<String, dynamic>> nexorPool = [];
  bool isNexorImporting = false;
  String nexorError = '';

  List<LamixNumber> lamixPool = [];
  bool isLamixImporting = false;
  String lamixImportError = '';
  int lamixImportProgress = 0;
  String lamixFilterCountry = '';

  Timer? _pollingTimer;
  Timer? _tickerTimer;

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
          if (n.server != 'LamixSMS' && n.server != 'NexorSMS') {
            activeNumbers[i] = n.copyWith(status: 'expired');
            needsUpdate = true;
          }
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
    customZebraKey = prefs.getString('customZebraKey') ?? '';
    customMkKey = prefs.getString('customMkKey') ?? '';
    customStexKey = prefs.getString('customStexKey') ?? '';
    customNexorKey = prefs.getString('customNexorKey') ?? '';
    lamixToken = prefs.getString('lamixToken') ?? '';
    
    // LOAD FITUR BARU
    autoDeleteUsed = prefs.getBool('autoDeleteUsed') ?? false;

    final nexorJson = prefs.getString('nexorPool');
    if (nexorJson != null) {
      try { nexorPool = List<Map<String, dynamic>>.from(jsonDecode(nexorJson)); } catch (e) { nexorPool = []; }
    }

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
          if (activeNumbers[i].status == 'pending' && activeNumbers[i].timeLeft == Duration.zero && activeNumbers[i].server != 'LamixSMS' && activeNumbers[i].server != 'NexorSMS') {
            activeNumbers[i] = activeNumbers[i].copyWith(status: 'expired');
          }
        }
      } catch (e) { activeNumbers = []; }
    }

    selectedPlatform = prefs.getString('selectedPlatform') ?? '';
    selectedRange = prefs.getString('selectedRange') ?? '';
    selectedMkRange = prefs.getString('selectedMkRange') ?? '';
    selectedStexPlatform = prefs.getString('selectedStexPlatform') ?? '';
    selectedStexRange = prefs.getString('selectedStexRange') ?? '';
    
    final logsJson = prefs.getString('liveLogs');
    if (logsJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(logsJson);
        liveLogs = decoded.map((e) => OtpLog.fromJson(e)).toList();
      } catch (e) { liveLogs = []; }
    }

    notifyListeners();
    await fetchPlatforms();
    
    if (activeNumbers.any((n) => n.status == 'pending')) {
      startPolling();
    }
  }

  Future<void> _saveSession() async {
    final prefs = await SharedPreferences.getInstance();
    final activeJson = jsonEncode(activeNumbers.map((e) => e.toJson()).toList());
    await prefs.setString('activeNumbers', activeJson);
    
    await prefs.setString('selectedPlatform', selectedPlatform);
    await prefs.setString('selectedRange', selectedRange);
    await prefs.setString('selectedMkRange', selectedMkRange);
    await prefs.setString('selectedStexPlatform', selectedStexPlatform);
    await prefs.setString('selectedStexRange', selectedStexRange);
    
    final logsJson = jsonEncode(liveLogs.map((e) => e.toJson()).toList());
    await prefs.setString('liveLogs', logsJson);
    final poolJson = jsonEncode(lamixPool.map((e) => e.toJson()).toList());
    await prefs.setString('lamixPool', poolJson);
    await prefs.setString('nexorPool', jsonEncode(nexorPool));
    await prefs.setBool('autoDeleteUsed', autoDeleteUsed);
  }

  void setAutoDeleteUsed(bool val) async {
    autoDeleteUsed = val;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('autoDeleteUsed', val);
    notifyListeners();
  }

  void switchServer(String server) async {
    if (selectedServer == server) return;
    selectedServer = server;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server', server);
    notifyListeners();
    fetchPlatforms();
    
    if (server != 'LamixSMS' && server != 'NexorSMS' && activeNumbers.any((n) => n.server == server && n.status == 'pending')) {
      startPolling();
    }
  }

  void updateApiSettings(bool isCustom, String zebraKey, String mkKey, String stexKey, String nexorKey) async {
    useCustomApi = isCustom;
    customZebraKey = zebraKey;
    customMkKey = mkKey;
    customStexKey = stexKey;
    customNexorKey = nexorKey;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('useCustomApi', isCustom);
    await prefs.setString('customZebraKey', zebraKey);
    await prefs.setString('customMkKey', mkKey);
    await prefs.setString('customStexKey', stexKey);
    await prefs.setString('customNexorKey', nexorKey);
    notifyListeners();
    fetchPlatforms();
  }

  void updateLamixToken(String token) async {
    lamixToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lamixToken', token);
    notifyListeners();
  }

  String get activeApiKey {
    if (selectedServer == 'ZebraSMS') {
      return (useCustomApi && customZebraKey.isNotEmpty) ? customZebraKey.trim() : AppConstants.defaultZebraApiKey;
    }
    if (selectedServer == 'MKNetwork') {
      return (useCustomApi && customMkKey.isNotEmpty) ? customMkKey.trim() : AppConstants.defaultMkApiKey;
    }
    if (selectedServer == 'StexSMS') {
      return (useCustomApi && customStexKey.isNotEmpty) ? customStexKey.trim() : AppConstants.defaultStexApiKey;
    }
    if (selectedServer == 'NexorSMS') {
      return (useCustomApi && customNexorKey.isNotEmpty) ? customNexorKey.trim() : AppConstants.defaultNexorApiKey;
    }
    return '';
  }

  String get lamixApiKey {
    if (lamixToken.isNotEmpty) return lamixToken.trim();
    return AppConstants.defaultLamixApiKey;
  }

  bool get usingDefaultLamix => lamixToken.trim().isEmpty;

  Future<void> fetchPlatforms() async {
    if (selectedServer == 'LamixSMS' || selectedServer == 'NexorSMS') { notifyListeners(); return; }
    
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
      } else {
        platforms.clear(); selectedPlatform = ''; selectedRange = '';
      }
    } 
    else if (selectedServer == 'MKNetwork') {
      platforms.clear(); stexRanges.clear();
      isMkLoading = true; mkError = ''; mkRanges.clear(); selectedMkRange = '';
      notifyListeners();

      final res = await ApiService.getMkAccessList(activeApiKey);
      isMkLoading = false;
      if (res == null) { mkError = 'No response'; notifyListeners(); return; }
      final metaCode = res['meta'] is Map ? res['meta']['code'] : null;
      if (metaCode != 200) {
        mkError = 'HTTP ${res['_status_code']} | code=$metaCode'; notifyListeners(); return;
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
      if (rangeField != null) {
        if (rangeField != 'range') {
          for (var item in parsedItems) { item['range'] = item[rangeField]; }
        }
        mkRanges = parsedItems;
        final exists = mkRanges.any((r) => r['range'].toString() == selectedMkRange);
        if (!exists || selectedMkRange.isEmpty) selectedMkRange = mkRanges[0]['range'].toString();
        mkError = '';
      } else {
        mkError = 'No "range" field';
      }
    } 
    else if (selectedServer == 'StexSMS') {
      platforms.clear(); mkRanges.clear();
      isStexLoading = true; stexError = ''; stexRanges.clear(); selectedStexRange = ''; selectedStexPlatform = '';
      notifyListeners();

      final res = await ApiService.getStexLiveAccess(activeApiKey);
      isStexLoading = false;
      if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
        final services = res['data']['services'] as List;
        for (var srv in services) {
          final sid = srv['sid'].toString();
          final ranges = srv['ranges'] as List;
          for (var r in ranges) {
            stexRanges.add({'sid': sid, 'range': r.toString()});
          }
        }
        if (stexRanges.isNotEmpty) {
          if (selectedStexPlatform.isEmpty) {
            selectedStexPlatform = stexRanges[0]['sid'];
            selectedStexRange = stexRanges[0]['range'];
          }
        }
      } else {
        stexError = 'Failed to load Stex ranges';
      }
    }
    notifyListeners();
  }

  List<Map<String, dynamic>> _toMapList(List list) =>
      list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

  void requestNumber(String customRange) async {
    if (selectedServer == 'LamixSMS' || selectedServer == 'NexorSMS') return;
    isLoading = true;
    notifyListeners();

    if (selectedServer == 'ZebraSMS') {
      final rangeToUse = customRange.isNotEmpty ? customRange : selectedRange;
      if (rangeToUse.isEmpty) { isLoading = false; notifyListeners(); return; }
      
      final res = await ApiService.requestZebraNumber(activeApiKey, rangeToUse);
      if (res != null && res['meta'] != null && res['meta']['code'] == 0) {
        final row = res['data']['rows'][0];
        activeNumbers.insert(0, ActiveNumber(id: DateTime.now().millisecondsSinceEpoch.toString(), server: 'ZebraSMS', number: row['number'], range: rangeToUse, status: 'pending', expiresAt: DateTime.now().add(const Duration(minutes: 20))));
        Clipboard.setData(ClipboardData(text: row['number']));
        startPolling();
      }
    } 
    else if (selectedServer == 'MKNetwork') {
      final rangeToUse = customRange.isNotEmpty ? customRange : selectedMkRange;
      if (rangeToUse.isEmpty) { isLoading = false; notifyListeners(); return; }

      final res = await ApiService.requestMkNumber(activeApiKey, rangeToUse);
      if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
        final data = res['data'];
        activeNumbers.insert(0, ActiveNumber(id: DateTime.now().millisecondsSinceEpoch.toString(), server: 'MKNetwork', number: data['number'], range: rangeToUse, status: 'pending', expiresAt: DateTime.now().add(Duration(seconds: data['seconds_remaining'] ?? 900)), requestId: data['request_id']));
        Clipboard.setData(ClipboardData(text: data['number']));
        startPolling();
      }
    } 
    else if (selectedServer == 'StexSMS') {
      final rangeToUse = customRange.isNotEmpty ? customRange : selectedStexRange.replaceAll('XXX', '');
      if (rangeToUse.isEmpty) { isLoading = false; notifyListeners(); return; }

      final res = await ApiService.requestStexNumber(activeApiKey, rangeToUse);
      if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
        final data = res['data'];
        activeNumbers.insert(0, ActiveNumber(id: DateTime.now().millisecondsSinceEpoch.toString(), server: 'StexSMS', number: data['full_number'], range: rangeToUse, status: 'pending', expiresAt: DateTime.now().add(const Duration(minutes: 20))));
        Clipboard.setData(ClipboardData(text: data['full_number']));
        startPolling();
      }
    }
    
    isLoading = false; notifyListeners(); _saveSession();
  }

  void startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
      bool hasPending = false;

      // Poll Zebra
      final zebraPending = activeNumbers.where((n) => n.server == 'ZebraSMS' && n.status == 'pending').toList();
      if (zebraPending.isNotEmpty) {
        hasPending = true;
        final res = await ApiService.checkZebraUpdates(activeApiKey);
        if (res != null && res['data'] != null && res['data']['rows'] != null) {
          final rows = res['data']['rows'] as List;
          for (var row in rows) {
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

      // Poll MK
      final mkPending = activeNumbers.where((n) => n.server == 'MKNetwork' && n.status == 'pending' && n.requestId != null).toList();
      if (mkPending.isNotEmpty) {
        hasPending = true;
        final ids = mkPending.map((e) => e.requestId!).toList();
        final res = await ApiService.checkMkStatus(activeApiKey, ids);
        if (res != null && res['data'] != null && res['data']['results'] != null) {
          final results = res['data']['results'] as List;
          for (var r in results) {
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

      // Poll Stex
      final stexPending = activeNumbers.where((n) => n.server == 'StexSMS' && n.status == 'pending').toList();
      if (stexPending.isNotEmpty) {
        hasPending = true;
        final res = await ApiService.checkStexOtp(activeApiKey);
        if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
          final otps = res['data']['otps'] as List;
          for (var o in otps) {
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

      // Poll Lamix (Multi-number support)
      final lamixPending = activeNumbers.where((n) => n.server == 'LamixSMS' && n.status == 'pending').toList();
      if (lamixPending.isNotEmpty) {
        hasPending = true;
        final res = await ApiService.getLamixMessages(lamixApiKey, limit: 50);
        if (res != null && res['records'] is List) {
          final records = res['records'] as List;
          for (var rec in records) {
            final num = rec['number']?.toString().replaceAll(RegExp(r'[^0-9]'), '');
            if (num == null) continue;
            final idx = activeNumbers.indexWhere((n) => n.number.replaceAll('+', '') == num && n.status == 'pending');
            if (idx != -1) {
              final msg = rec['content']?.toString() ?? '';
              final otp = _extractOtp(msg);
              activeNumbers[idx] = activeNumbers[idx].copyWith(status: 'success', otp: otp, fullSms: msg);
              _addLiveLog(num, otp, msg, 'LamixSMS');
              Clipboard.setData(ClipboardData(text: otp));
              
              // FITUR BARU: Hapus Lamix otomatis jika diaktifkan
              if (autoDeleteUsed) {
                lamixPool.removeWhere((e) => e.number == num);
                _saveSession();
              }
            }
          }
        }
      }

      // Poll Nexor
      final nexorPending = activeNumbers.where((n) => n.server == 'NexorSMS' && n.status == 'pending').toList();
      if (nexorPending.isNotEmpty) {
        hasPending = true;
        for (var n in nexorPending) {
          final res = await ApiService.getNexorMessage(activeApiKey, n.number);
          if (res != null && res['msg'] != null) {
            final idx = activeNumbers.indexWhere((e) => e.id == n.id && e.status == 'pending');
            if (idx != -1) {
              final msg = res['msg']?.toString() ?? '';
              final otp = _extractOtp(msg);
              activeNumbers[idx] = activeNumbers[idx].copyWith(status: 'success', otp: otp, fullSms: msg);
              _addLiveLog(n.number, otp, msg, 'NexorSMS');
              Clipboard.setData(ClipboardData(text: otp));

              // FITUR BARU: Hapus Nexor otomatis jika diaktifkan
              if (autoDeleteUsed) {
                nexorPool.removeWhere((e) => e['number'].toString().contains(n.number.replaceAll('+', '')));
                _saveSession();
              }
            }
          }
        }
      }

      if (!hasPending) {
        timer.cancel();
      } else {
        notifyListeners();
        _saveSession();
      }
    });
  }

  String _extractOtp(String msg) {
    final match = RegExp(r'\b\d{4,8}\b').firstMatch(msg);
    return match != null ? match.group(0)! : msg;
  }

  void _addLiveLog(String number, String otp, String fullMsg, String server) {
    if (liveLogs.isNotEmpty) {
      final recent = liveLogs[0];
      if (recent.pureOtp == otp && recent.server == server) return;
    }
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

  // =============== NEXOR POOL ===============
  Future<void> importNexorNumbers() async {
    isNexorImporting = true;
    nexorError = '';
    notifyListeners();

    final res = await ApiService.getNexorNumbers(activeApiKey);
    isNexorImporting = false;
    
    if (res != null && res['data'] is List) {
      nexorPool = List<Map<String, dynamic>>.from(res['data']);
    } else {
      nexorError = 'Failed to fetch numbers from Nexor';
    }
    notifyListeners();
    _saveSession();
  }

  void addNexorToActive(String number, String range) {
    final cleanNum = '+${number.replaceAll('+', '')}';
    if (activeNumbers.any((n) => n.number == cleanNum && n.status == 'pending')) return;
    
    activeNumbers.insert(0, ActiveNumber(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      server: 'NexorSMS',
      number: cleanNum,
      range: range,
      status: 'pending',
      expiresAt: DateTime.now().add(const Duration(days: 365)),
    ));
    
    Clipboard.setData(ClipboardData(text: cleanNum));
    notifyListeners();
    _saveSession();
    startPolling();
  }

  // =============== LAMIX POOL ===============
  void setLamixFilterCountry(String c) { lamixFilterCountry = c; notifyListeners(); }
  List<LamixNumber> getFilteredPool() => lamixPool.where((n) => lamixFilterCountry.isEmpty || n.country == lamixFilterCountry).toList();
  List<String> get allCountries { final set = <String>{}; for (var n in lamixPool) { if (n.country.isNotEmpty && n.country != 'Unknown') set.add(n.country); } return set.toList()..sort(); }
  List<LamixNumber> getRandomCandidates(int count) { 
    final activeLamixNums = activeNumbers.where((n) => n.server == 'LamixSMS' && n.status == 'pending').map((e) => e.number).toSet();
    final f = getFilteredPool().where((n) => !activeLamixNums.contains('+${n.number}') && !activeLamixNums.contains(n.number)).toList(); 
    if (f.isEmpty) return []; 
    f.shuffle(Random()); 
    return f.take(count).toList(); 
  }

  void clearLamixPool() { lamixPool.clear(); notifyListeners(); _saveSession(); }
  void deleteLamixNumber(String number) {
    lamixPool.removeWhere((e) => e.number == number);
    activeNumbers.removeWhere((e) => e.server == 'LamixSMS' && e.number.contains(number));
    notifyListeners(); _saveSession();
  }

  Future<void> importLamixNumbers() async {
    if (lamixApiKey.isEmpty) { lamixImportError = 'No Lamix API available.'; notifyListeners(); return; }
    isLamixImporting = true; lamixImportError = ''; lamixImportProgress = 0; notifyListeners();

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

    while (true) {
      final res = await ApiService.getLamixNumbers(lamixApiKey, after: cursor, limit: 500);
      if (res == null) { lamixImportError = 'No response'; break; }
      if (res['_error'] == true) { lamixImportError = 'Error HTTP ${res['_status_code']}'; break; }
      final records = res['records'];
      if (records is! List || records.isEmpty) break;

      for (var rec in records) {
        final number = rec['number']?.toString().replaceAll(RegExp(r'[^0-9]'), '') ?? '';
        if (number.isEmpty || existingNumbers.contains(number)) continue;
        totalFetched++;
        final rangeId = rec['rangeId']?.toString() ?? '';
        lamixPool.add(LamixNumber(number: number, country: rec['range']?.toString() ?? rangeIdToName[rangeId] ?? 'Unknown', rangePrefix: rangeIdToPrefix[rangeId] ?? ''));
        existingNumbers.add(number);
      }
      lamixImportProgress = totalFetched; notifyListeners();
      final nextCursor = res['nextCursor']?.toString();
      if (nextCursor == null || nextCursor.isEmpty) break;
      cursor = nextCursor;
      await Future.delayed(const Duration(milliseconds: 1100));
    }
    isLamixImporting = false; notifyListeners(); await _saveSession();
  }

  void addLamixToActive(LamixNumber ln) {
    final cleanNum = '+${ln.number}';
    if (activeNumbers.any((n) => n.number == cleanNum && n.status == 'pending')) return;
    activeNumbers.insert(0, ActiveNumber(id: DateTime.now().millisecondsSinceEpoch.toString(), server: 'LamixSMS', number: cleanNum, range: ln.country, status: 'pending', expiresAt: DateTime.now().add(const Duration(days: 365))));
    Clipboard.setData(ClipboardData(text: cleanNum)); notifyListeners(); _saveSession(); startPolling();
  }

  void setZebraPlatform(String platform) {
    selectedPlatform = platform;
    final p = platforms.firstWhere((e) => e['sender'].toString() == platform, orElse: () => platforms.isNotEmpty ? platforms[0] : <String, dynamic>{});
    if (p.isNotEmpty) { final ranges = p['ranges']; selectedRange = (ranges is List && ranges.isNotEmpty) ? ranges[0].toString() : ''; }
    notifyListeners(); _saveSession();
  }

  void setZebraRange(String range) { selectedRange = range; notifyListeners(); _saveSession(); }
  void setMkRange(String range) { selectedMkRange = range; notifyListeners(); _saveSession(); }
  void setStexPlatform(String platform, String range) { selectedStexPlatform = platform; selectedStexRange = range; notifyListeners(); _saveSession(); }
  void setStexRange(String range) { selectedStexRange = range; notifyListeners(); _saveSession(); }
  void clearLogs() { liveLogs.clear(); notifyListeners(); _saveSession(); }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _tickerTimer?.cancel();
    super.dispose();
  }
}
