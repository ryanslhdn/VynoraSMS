import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/otp_log.dart';
import '../models/lamix_number.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';

class AppState extends ChangeNotifier {
  String selectedServer = 'ZebraSMS';
  bool useCustomApi = false;
  String customApiKey = '';
  
  String currentNumber = 'No number yet';
  String currentOtp = 'Waiting for SMS...';
  String currentFullSms = '';
  bool isLoading = false;
  List<OtpLog> liveLogs = [];

  List<Map<String, dynamic>> platforms = [];
  String selectedPlatform = '';
  String selectedRange = '';

  List<Map<String, dynamic>> mkRanges = [];
  String selectedMkRange = '';
  bool isMkLoading = false;
  String mkError = '';

  // LAMIX
  String lamixToken = '';
  String lamixNumber = '';
  bool isLamixMonitoring = false;
  DateTime? lamixLastCheck;
  final Set<String> _lamixSeenMsg = {};
  String lamixError = '';

  List<LamixNumber> lamixPool = [];
  bool isLamixImporting = false;
  String lamixImportError = '';
  int lamixImportProgress = 0;
  String lamixFilterCountry = '';

  Timer? _pollingTimer;
  Timer? _lamixPollingTimer;
  int? _mkRequestId;

  AppState() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    selectedServer = prefs.getString('server') ?? 'ZebraSMS';
    useCustomApi = prefs.getBool('useCustomApi') ?? false;
    customApiKey = prefs.getString('customApiKey') ?? '';

    lamixToken = prefs.getString('lamixToken') ?? '';
    lamixNumber = prefs.getString('lamixNumber') ?? '';
    isLamixMonitoring = prefs.getBool('isLamixMonitoring') ?? false;
    final lc = prefs.getString('lamixLastCheck');
    lamixLastCheck = lc != null ? DateTime.tryParse(lc) : null;

    final poolJson = prefs.getString('lamixPool');
    if (poolJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(poolJson);
        lamixPool = decoded.map((e) => LamixNumber.fromJson(e)).toList();
      } catch (e) {
        lamixPool = [];
      }
    }

    selectedPlatform = prefs.getString('selectedPlatform') ?? '';
    selectedRange = prefs.getString('selectedRange') ?? '';
    selectedMkRange = prefs.getString('selectedMkRange') ?? '';
    
    currentNumber = prefs.getString('sess_${selectedServer}_number') 
        ?? prefs.getString('currentNumber') 
        ?? 'No number yet';
    currentOtp = prefs.getString('sess_${selectedServer}_otp') 
        ?? prefs.getString('currentOtp') 
        ?? 'Waiting for SMS...';
    currentFullSms = prefs.getString('sess_${selectedServer}_fullSms') 
        ?? prefs.getString('currentFullSms') 
        ?? '';
    if (selectedServer == 'MKNetwork') {
      _mkRequestId = prefs.getInt('sess_${selectedServer}_mkRequestId') 
          ?? prefs.getInt('mkRequestId');
    } else {
      _mkRequestId = null;
    }
    
    final logsJson = prefs.getString('liveLogs');
    if (logsJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(logsJson);
        liveLogs = decoded.map((e) => OtpLog.fromJson(e)).toList();
      } catch (e) { liveLogs = []; }
    }

    notifyListeners();
    await fetchPlatforms();

    if (selectedServer == 'LamixSMS') {
      if (isLamixMonitoring && lamixNumber.isNotEmpty) {
        _resumeLamix();
      }
    } else if (currentNumber != 'No number yet' && 
        !currentNumber.startsWith('Failed') && 
        !currentNumber.startsWith('Requesting') &&
        !currentNumber.startsWith('Please') &&
        currentOtp == 'Waiting for SMS...') {
      startPolling();
    }
  }

  Future<void> _saveSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currentNumber', currentNumber);
    await prefs.setString('currentOtp', currentOtp);
    await prefs.setString('currentFullSms', currentFullSms);
    if (_mkRequestId != null) {
      await prefs.setInt('mkRequestId', _mkRequestId!);
    } else {
      await prefs.remove('mkRequestId');
    }
    await prefs.setString('selectedPlatform', selectedPlatform);
    await prefs.setString('selectedRange', selectedRange);
    await prefs.setString('selectedMkRange', selectedMkRange);
    await prefs.setString('lamixNumber', lamixNumber);
    await prefs.setBool('isLamixMonitoring', isLamixMonitoring);
    if (lamixLastCheck != null) {
      await prefs.setString('lamixLastCheck', lamixLastCheck!.toIso8601String());
    } else {
      await prefs.remove('lamixLastCheck');
    }
    final logsJson = jsonEncode(liveLogs.map((e) => e.toJson()).toList());
    await prefs.setString('liveLogs', logsJson);
    final poolJson = jsonEncode(lamixPool.map((e) => e.toJson()).toList());
    await prefs.setString('lamixPool', poolJson);

    await prefs.setString('sess_${selectedServer}_number', currentNumber);
    await prefs.setString('sess_${selectedServer}_otp', currentOtp);
    await prefs.setString('sess_${selectedServer}_fullSms', currentFullSms);
    if (_mkRequestId != null) {
      await prefs.setInt('sess_${selectedServer}_mkRequestId', _mkRequestId!);
    }
  }

  Future<void> _savePendingOtpForServer(String srv, String otp, String fullSms) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sess_${srv}_otp', otp);
    await prefs.setString('sess_${srv}_fullSms', fullSms);
  }

  Future<void> _loadSessionForServer(String srv) async {
    final prefs = await SharedPreferences.getInstance();
    
    if (srv == 'LamixSMS' && isLamixMonitoring && lamixNumber.isNotEmpty) {
      currentNumber = lamixNumber;
      currentOtp = prefs.getString('sess_LamixSMS_otp') ?? 'Waiting for SMS...';
      currentFullSms = prefs.getString('sess_LamixSMS_fullSms') ?? '';
      _mkRequestId = null;
      _lamixPollingTimer?.cancel();
      _lamixPollingTimer = Timer.periodic(const Duration(seconds: 4), (_) => _pollLamix());
      return;
    }
    
    currentNumber = prefs.getString('sess_${srv}_number') ?? 'No number yet';
    currentOtp = prefs.getString('sess_${srv}_otp') ?? 'Waiting for SMS...';
    currentFullSms = prefs.getString('sess_${srv}_fullSms') ?? '';
    
    if (srv == 'MKNetwork') {
      _mkRequestId = prefs.getInt('sess_${srv}_mkRequestId');
    } else {
      _mkRequestId = null;
    }
  }

  void updateSettings(String server, bool isCustom, String apiKey) async {
    final switching = server != selectedServer;
    if (switching) {
      await _saveSession();
      selectedServer = server;
      await _loadSessionForServer(server);
      notifyListeners();
      
      _pollingTimer?.cancel();
      if (server == 'ZebraSMS' && 
          currentNumber != 'No number yet' && 
          !currentNumber.startsWith('Failed') &&
          !currentNumber.startsWith('Requesting') &&
          !currentNumber.startsWith('Please') &&
          currentOtp == 'Waiting for SMS...') {
        startPolling();
      } else if (server == 'MKNetwork' && _mkRequestId != null && currentOtp == 'Waiting for SMS...') {
        startPolling();
      }
    }
    
    useCustomApi = isCustom;
    customApiKey = apiKey;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server', server);
    await prefs.setBool('useCustomApi', isCustom);
    await prefs.setString('customApiKey', apiKey);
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
    if (useCustomApi && customApiKey.isNotEmpty) return customApiKey.trim();
    return selectedServer == 'ZebraSMS' ? AppConstants.defaultZebraApiKey : AppConstants.defaultMkApiKey;
  }

  String get lamixApiKey {
    if (lamixToken.isNotEmpty) return lamixToken.trim();
    return AppConstants.defaultLamixApiKey;
  }

  bool get usingDefaultLamix => lamixToken.trim().isEmpty;

  List<LamixNumber> getRandomCandidates(int count) {
    final filtered = getFilteredPool().where((n) => n.number != lamixNumber).toList();
    if (filtered.isEmpty) return [];
    filtered.shuffle(Random());
    return filtered.take(count).toList();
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

  void deleteLamixNumber(String number) {
    lamixPool.removeWhere((e) => e.number == number);
    if (lamixNumber == number) {
      stopLamixMonitoring();
      currentNumber = 'No number yet';
      currentOtp = 'Waiting for SMS...';
      lamixNumber = '';
      notifyListeners();
    }
    notifyListeners();
    _saveSession();
  }

  List<LamixNumber> getFilteredPool() {
    return lamixPool.where((n) {
      if (lamixFilterCountry.isNotEmpty && n.country != lamixFilterCountry) return false;
      return true;
    }).toList();
  }

  List<String> get allCountries {
    final set = <String>{};
    for (var n in lamixPool) {
      if (n.country.isNotEmpty && n.country != 'Unknown') set.add(n.country);
    }
    final list = set.toList()..sort();
    return list;
  }

  void setLamixFilterCountry(String c) {
    lamixFilterCountry = c;
    notifyListeners();
  }

  void clearLamixFilters() {
    lamixFilterCountry = '';
    notifyListeners();
  }

  void clearLamixPool() {
    lamixPool.clear();
    notifyListeners();
    _saveSession();
  }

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

  void requestNumber(String customRange) async {
    if (selectedServer == 'LamixSMS') return;
    isLoading = true;
    currentNumber = 'Requesting number...';
    currentOtp = 'Waiting for SMS...';
    currentFullSms = '';
    _mkRequestId = null;
    notifyListeners(); _saveSession();

    String rangeToUse;
    if (customRange.isNotEmpty) rangeToUse = customRange;
    else if (selectedServer == 'ZebraSMS' && selectedRange.isNotEmpty) rangeToUse = selectedRange;
    else if (selectedServer == 'MKNetwork' && selectedMkRange.isNotEmpty) rangeToUse = selectedMkRange;
    else rangeToUse = '';

    if (rangeToUse.isEmpty) {
      currentNumber = 'Please select a range first';
      isLoading = false; notifyListeners(); _saveSession();
      return;
    }

    if (selectedServer == 'ZebraSMS') {
      final res = await ApiService.requestZebraNumber(activeApiKey, rangeToUse);
      if (res != null && res['meta'] != null && res['meta']['code'] == 0) {
        currentNumber = res['data']['rows'][0]['number'];
        Clipboard.setData(ClipboardData(text: currentNumber));
        startPolling();
      } else {
        currentNumber = 'Failed to get number';
      }
    } else {
      final res = await ApiService.requestMkNumber(activeApiKey, rangeToUse);
      if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
        currentNumber = res['data']['number'];
        _mkRequestId = res['data']['request_id'];
        Clipboard.setData(ClipboardData(text: currentNumber));
        startPolling();
      } else {
        currentNumber = 'Failed to get number';
      }
    }
    isLoading = false; notifyListeners(); _saveSession();
  }

  void startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
      if (selectedServer == 'ZebraSMS') {
        final res = await ApiService.checkZebraUpdates(activeApiKey);
        if (res != null && res['data'] != null && res['data']['rows'] != null && res['data']['rows'].isNotEmpty) {
          final latest = res['data']['rows'][0];
          if (latest['number'] == currentNumber) {
            _handleNewOtp(latest['message'], sourceServer: 'ZebraSMS');
            timer.cancel();
          }
        }
      } else if (selectedServer == 'MKNetwork') {
        if (_mkRequestId == null) return;
        final res = await ApiService.checkMkStatus(activeApiKey, _mkRequestId!);
        if (res != null && res['data'] != null && res['data']['results'] != null && res['data']['results'].isNotEmpty) {
          final status = res['data']['results'][0];
          if (status['status'] == 'success' || status['status'] == 'multiple') {
            _handleNewOtp(status['full_sms'], sourceServer: 'MKNetwork');
            timer.cancel();
          }
        }
      }
    });
  }

  void monitorLamixNumber(LamixNumber ln) async {
    // BUG FIX: Cancel timer DULU sebelum fetch baseline
    _lamixPollingTimer?.cancel();
    _lamixPollingTimer = null;

    lamixNumber = ln.number;
    lamixError = '';
    isLamixMonitoring = true;
    currentNumber = ln.number;
    currentOtp = 'Waiting for SMS...';
    currentFullSms = '';
    _lamixSeenMsg.clear();
    lamixLastCheck = DateTime.now().toUtc().subtract(const Duration(seconds: 5));
    ln.lastUsedAt = DateTime.now();
    notifyListeners();
    _saveSession();

    final baseline = await ApiService.getLamixMessages(lamixApiKey, lamixNumber, limit: 10);
    if (baseline != null && baseline['records'] is List) {
      for (var rec in (baseline['records'] as List)) {
        // Filter ketat berdasarkan nomor
        final recNum = rec['number']?.toString().replaceAll(RegExp(r'[^0-9]'), '');
        if (recNum == lamixNumber) {
          _lamixSeenMsg.add('${rec['time']}|${rec['content']}');
        }
      }
    }

    _lamixPollingTimer = Timer.periodic(const Duration(seconds: 4), (_) => _pollLamix());
  }

  void _resumeLamix() {
    _lamixPollingTimer?.cancel();
    isLamixMonitoring = true;
    currentNumber = lamixNumber;
    _lamixSeenMsg.clear();
    notifyListeners();
    ApiService.getLamixMessages(lamixApiKey, lamixNumber, limit: 10).then((baseline) {
      if (baseline != null && baseline['records'] is List) {
        for (var rec in (baseline['records'] as List)) {
          final recNum = rec['number']?.toString().replaceAll(RegExp(r'[^0-9]'), '');
          if (recNum == lamixNumber) {
            _lamixSeenMsg.add('${rec['time']}|${rec['content']}');
          }
        }
      }
    });
    _lamixPollingTimer = Timer.periodic(const Duration(seconds: 4), (_) => _pollLamix());
  }

  Future<void> _pollLamix() async {
    if (!isLamixMonitoring) return;
    if (lamixNumber.isEmpty) return;
    final res = await ApiService.getLamixMessages(lamixApiKey, lamixNumber, limit: 20);
    if (res == null) return;
    if (res['_error'] == true) {
      lamixError = 'Polling error: HTTP ${res['_status_code']}';
      notifyListeners(); return;
    }
    lamixError = '';
    if (res['records'] is List) {
      final records = res['records'] as List;
      for (var rec in records.reversed) {
        // BUG FIX: Strict check, abaikan pesan jika bukan untuk nomor aktif
        final recNum = rec['number']?.toString().replaceAll(RegExp(r'[^0-9]'), '');
        if (recNum != lamixNumber) continue;

        final key = '${rec['time']}|${rec['content']}';
        if (!_lamixSeenMsg.contains(key)) {
          _lamixSeenMsg.add(key);
          _handleNewOtp(rec['content']?.toString() ?? '', sourceServer: 'LamixSMS', customNumber: rec['number']?.toString());
        }
      }
    }
  }

  void stopLamixMonitoring() {
    _lamixPollingTimer?.cancel();
    _lamixPollingTimer = null;
    isLamixMonitoring = false;
    notifyListeners();
    _saveSession();
  }

  Future<void> _handleNewOtp(String fullMessage, {String sourceServer = 'ZebraSMS', String? customNumber}) async {
    // BUG FIX: Jangan update UI jika OTP bukan untuk nomor aktif
    if (sourceServer == 'LamixSMS' && customNumber != null) {
      final cleanCustom = customNumber.replaceAll(RegExp(r'[^0-9]'), '');
      if (cleanCustom != lamixNumber) return;
    }

    RegExp regExp = RegExp(r'\b\d{4,8}\b');
    Match? match = regExp.firstMatch(fullMessage);
    String extractedOtp = match != null ? match.group(0)! : fullMessage;

    liveLogs.insert(0, OtpLog(
      number: customNumber ?? currentNumber,
      pureOtp: extractedOtp,
      fullSms: fullMessage,
      server: sourceServer,
      time: DateTime.now().toString().substring(11, 19),
    ));

    if (selectedServer == sourceServer) {
      currentOtp = extractedOtp;
      currentFullSms = fullMessage;
    } else {
      await _savePendingOtpForServer(sourceServer, extractedOtp, fullMessage);
    }

    Clipboard.setData(ClipboardData(text: extractedOtp));
    notifyListeners();
    await _saveSession();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _lamixPollingTimer?.cancel();
    super.dispose();
  }
}
