import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/otp_log.dart';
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

  // Zebra
  List<Map<String, dynamic>> platforms = [];
  String selectedPlatform = '';
  String selectedRange = '';

  // MK
  List<Map<String, dynamic>> mkRanges = [];
  String selectedMkRange = '';
  bool isMkLoading = false;
  String mkError = '';

  Timer? _pollingTimer;
  int? _mkRequestId;

  AppState() {
    _loadSettings();
  }

  // ============ LOAD & SAVE ============
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Pengaturan
    selectedServer = prefs.getString('server') ?? 'ZebraSMS';
    useCustomApi = prefs.getBool('useCustomApi') ?? false;
    customApiKey = prefs.getString('customApiKey') ?? '';
    
    // Pilihan Terakhir
    selectedPlatform = prefs.getString('selectedPlatform') ?? '';
    selectedRange = prefs.getString('selectedRange') ?? '';
    selectedMkRange = prefs.getString('selectedMkRange') ?? '';
    
    // Sesi Aktif
    currentNumber = prefs.getString('currentNumber') ?? 'No number yet';
    currentOtp = prefs.getString('currentOtp') ?? 'Waiting for SMS...';
    currentFullSms = prefs.getString('currentFullSms') ?? '';
    _mkRequestId = prefs.getInt('mkRequestId');
    
    // Riwayat OTP
    final logsJson = prefs.getString('liveLogs');
    if (logsJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(logsJson);
        liveLogs = decoded.map((e) => OtpLog.fromJson(e)).toList();
      } catch (e) {
        liveLogs = [];
      }
    }

    notifyListeners();
    await fetchPlatforms();
    
    // AUTO RESUME: Jika sebelumnya sedang menunggu OTP, lanjutkan polling
    if (currentNumber != 'No number yet' && 
        !currentNumber.startsWith('Failed') && 
        !currentNumber.startsWith('Requesting') &&
        !currentNumber.startsWith('Please') &&
        currentOtp == 'Waiting for SMS...') {
      debugPrint('Resuming polling for $currentNumber');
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
    
    final logsJson = jsonEncode(liveLogs.map((e) => e.toJson()).toList());
    await prefs.setString('liveLogs', logsJson);
  }

  // ============ SETTINGS ============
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
  }

  String get activeApiKey {
    if (useCustomApi && customApiKey.isNotEmpty) return customApiKey.trim();
    return selectedServer == 'ZebraSMS' ? AppConstants.defaultZebraApiKey : AppConstants.defaultMkApiKey;
  }

  // ============ FETCH DATA ============
  Future<void> fetchPlatforms() async {
    if (selectedServer == 'ZebraSMS') {
      mkRanges.clear();
      selectedMkRange = '';
      mkError = '';
      isMkLoading = false;
      
      final res = await ApiService.getZebraLiveAccess(activeApiKey);
      if (res != null && res['meta'] != null && res['meta']['code'] == 0) {
        platforms = List<Map<String, dynamic>>.from(res['data']['rows']);
        if (platforms.isNotEmpty) {
          // Cek apakah pilihan lama masih ada
          final platformExists = platforms.any((p) => p['sender'].toString() == selectedPlatform);
          if (!platformExists || selectedPlatform.isEmpty) {
            selectedPlatform = platforms[0]['sender'].toString();
          }
          
          final p = platforms.firstWhere((element) => element['sender'].toString() == selectedPlatform);
          final r = p['ranges'];
          if (r is List && r.isNotEmpty) {
            final rangeExists = r.any((range) => range.toString() == selectedRange);
            if (!rangeExists || selectedRange.isEmpty) {
              selectedRange = r[0].toString();
            }
          } else {
            selectedRange = '';
          }
        }
      } else {
        platforms.clear();
        selectedPlatform = '';
        selectedRange = '';
      }
    } else {
      // === MK Network ===
      platforms.clear();
      selectedPlatform = '';
      selectedRange = '';

      isMkLoading = true;
      mkError = '';
      mkRanges.clear();
      selectedMkRange = '';
      notifyListeners();

      final res = await ApiService.getMkAccessList(activeApiKey);
      isMkLoading = false;

      if (res == null) {
        mkError = 'No response from server';
        notifyListeners();
        return;
      }

      final metaCode = res['meta'] is Map ? res['meta']['code'] : null;
      final statusCode = res['_status_code'];
      final rawBody = res['_raw_body']?.toString() ?? '';

      if (metaCode != 200) {
        final msg = res['message']?.toString() ?? '';
        mkError = 'HTTP $statusCode | code=$metaCode | $msg\n\nResponse: ${_truncate(rawBody, 200)}';
        notifyListeners();
        return;
      }

      List<Map<String, dynamic>> parsedItems = [];
      if (res['data'] is Map && res['data']['items'] is List) {
        parsedItems = _toMapList(res['data']['items'] as List);
      } else if (res['data'] is List) {
        parsedItems = _toMapList(res['data'] as List);
      } else if (res['data'] is Map && res['data']['ranges'] is List) {
        parsedItems = _toMapList(res['data']['ranges'] as List);
      }

      if (parsedItems.isEmpty) {
        mkError = 'No items found in response (HTTP $statusCode).\n\nRaw: ${_truncate(rawBody, 300)}';
        notifyListeners();
        return;
      }

      String? rangeField;
      for (final field in ['phone_range', 'range', 'prefix', 'range_prefix', 'number_prefix', 'code']) {
        if (parsedItems.any((item) => item[field] != null && item[field].toString().isNotEmpty)) {
          rangeField = field;
          break;
        }
      }

      if (rangeField == null) {
        final sampleKeys = parsedItems[0].keys.join(', ');
        mkError = 'Got ${parsedItems.length} items but no "range" field.\n\nAvailable keys: [$sampleKeys]';
        notifyListeners();
        return;
      }

      if (rangeField != 'range') {
        for (var item in parsedItems) {
          item['range'] = item[rangeField];
        }
      }

      mkRanges = parsedItems;
      
      // Cek apakah pilihan range MK lama masih ada
      final mkRangeExists = mkRanges.any((r) => r['range'].toString() == selectedMkRange);
      if (!mkRangeExists || selectedMkRange.isEmpty) {
        selectedMkRange = mkRanges[0]['range'].toString();
      }
      
      mkError = '';
    }
    notifyListeners();
  }

  List<Map<String, dynamic>> _toMapList(List list) {
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  String _truncate(String s, int max) {
    if (s.length <= max) return s;
    return '${s.substring(0, max)}...';
  }

  // ============ SELECTIONS ============
  void setZebraPlatform(String platform) {
    selectedPlatform = platform;
    final p = platforms.firstWhere(
      (element) => element['sender'].toString() == platform,
      orElse: () => platforms.isNotEmpty ? platforms[0] : <String, dynamic>{},
    );
    if (p.isNotEmpty) {
      final ranges = p['ranges'];
      if (ranges is List && ranges.isNotEmpty) {
        selectedRange = ranges[0].toString();
      } else {
        selectedRange = '';
      }
    }
    notifyListeners();
    _saveSession();
  }

  void setZebraRange(String range) {
    selectedRange = range;
    notifyListeners();
    _saveSession();
  }

  void setMkRange(String range) {
    selectedMkRange = range;
    notifyListeners();
    _saveSession();
  }

  void clearLogs() {
    liveLogs.clear();
    notifyListeners();
    _saveSession();
  }

  // ============ ACTION ============
  void requestNumber(String customRange) async {
    isLoading = true;
    currentNumber = 'Requesting number...';
    currentOtp = 'Waiting for SMS...';
    currentFullSms = '';
    _mkRequestId = null;
    notifyListeners();
    _saveSession();

    String rangeToUse;
    if (customRange.isNotEmpty) {
      rangeToUse = customRange;
    } else if (selectedServer == 'ZebraSMS' && selectedRange.isNotEmpty) {
      rangeToUse = selectedRange;
    } else if (selectedServer == 'MKNetwork' && selectedMkRange.isNotEmpty) {
      rangeToUse = selectedMkRange;
    } else {
      rangeToUse = '';
    }

    if (rangeToUse.isEmpty) {
      currentNumber = 'Please select a range first';
      isLoading = false;
      notifyListeners();
      _saveSession();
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
    isLoading = false;
    notifyListeners();
    _saveSession();
  }

  void startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
      if (selectedServer == 'ZebraSMS') {
        final res = await ApiService.checkZebraUpdates(activeApiKey);
        if (res != null && res['data'] != null && res['data']['rows'] != null && res['data']['rows'].isNotEmpty) {
          final latest = res['data']['rows'][0];
          if (latest['number'] == currentNumber) {
            _handleNewOtp(latest['message']);
            timer.cancel();
          }
        }
      } else {
        if (_mkRequestId == null) return;
        final res = await ApiService.checkMkStatus(activeApiKey, _mkRequestId!);
        if (res != null && res['data'] != null && res['data']['results'] != null && res['data']['results'].isNotEmpty) {
          final status = res['data']['results'][0];
          if (status['status'] == 'success' || status['status'] == 'multiple') {
            _handleNewOtp(status['full_sms']);
            timer.cancel();
          }
        }
      }
    });
  }

  void _handleNewOtp(String fullMessage) {
    RegExp regExp = RegExp(r'\b\d{4,8}\b');
    Match? match = regExp.firstMatch(fullMessage);
    String extractedOtp = match != null ? match.group(0)! : fullMessage;

    currentOtp = extractedOtp;
    currentFullSms = fullMessage;
    Clipboard.setData(ClipboardData(text: extractedOtp));

    liveLogs.insert(0, OtpLog(
      number: currentNumber,
      pureOtp: extractedOtp,
      fullSms: fullMessage,
      server: selectedServer,
      time: DateTime.now().toString().substring(11, 19),
    ));
    notifyListeners();
    _saveSession();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }
}
