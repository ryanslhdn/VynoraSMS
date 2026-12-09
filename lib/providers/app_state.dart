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

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    selectedServer = prefs.getString('server') ?? 'ZebraSMS';
    useCustomApi = prefs.getBool('useCustomApi') ?? false;
    customApiKey = prefs.getString('customApiKey') ?? '';
    notifyListeners();
    fetchPlatforms();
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
  }

  String get activeApiKey {
    if (useCustomApi && customApiKey.isNotEmpty) return customApiKey.trim();
    return selectedServer == 'ZebraSMS' ? AppConstants.defaultZebraApiKey : AppConstants.defaultMkApiKey;
  }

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
          selectedPlatform = platforms[0]['sender'].toString();
          final r = platforms[0]['ranges'];
          if (r is List && r.isNotEmpty) {
            selectedRange = r[0].toString();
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

      // === Try ALL possible parsing paths ===
      List<Map<String, dynamic>> parsedItems = [];

      // Path 1: data.items
      if (res['data'] is Map && res['data']['items'] is List) {
        parsedItems = _toMapList(res['data']['items'] as List);
      }
      // Path 2: data is array
      else if (res['data'] is List) {
        parsedItems = _toMapList(res['data'] as List);
      }
      // Path 3: data.ranges
      else if (res['data'] is Map && res['data']['ranges'] is List) {
        parsedItems = _toMapList(res['data']['ranges'] as List);
      }
      // Path 4: items at root
      else if (res['items'] is List) {
        parsedItems = _toMapList(res['items'] as List);
      }
      // Path 5: ranges at root
      else if (res['ranges'] is List) {
        parsedItems = _toMapList(res['ranges'] as List);
      }

      if (parsedItems.isEmpty) {
        mkError = 'No items found in response (HTTP $statusCode).\n\nRaw: ${_truncate(rawBody, 300)}';
        notifyListeners();
        return;
      }

      // Find the key that holds range prefix
      // Try common field names: range, prefix, range_prefix, number_prefix
      String? rangeField;
      for (final field in ['range', 'prefix', 'range_prefix', 'number_prefix', 'code']) {
        if (parsedItems.any((item) => item[field] != null && item[field].toString().isNotEmpty)) {
          rangeField = field;
          break;
        }
      }

      if (rangeField == null) {
        // No range field found — show what keys DO exist
        final sampleKeys = parsedItems[0].keys.join(', ');
        mkError = 'Got ${parsedItems.length} items but no "range" field.\n\nAvailable keys: [$sampleKeys]\n\nFirst item: ${_truncate(parsedItems[0].toString(), 200)}';
        notifyListeners();
        return;
      }

      // Normalize: copy range field to "range" key for consistency
      if (rangeField != 'range') {
        for (var item in parsedItems) {
          item['range'] = item[rangeField];
        }
      }

      mkRanges = parsedItems;
      selectedMkRange = mkRanges[0]['range'].toString();
      mkError = '';
      debugPrint('MK loaded ${mkRanges.length} items, first range: $selectedMkRange');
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
  }

  void setZebraRange(String range) {
    selectedRange = range;
    notifyListeners();
  }

  void setMkRange(String range) {
    selectedMkRange = range;
    notifyListeners();
  }

  void clearLogs() {
    liveLogs.clear();
    notifyListeners();
  }

  void requestNumber(String customRange) async {
    isLoading = true;
    currentNumber = 'Requesting number...';
    currentOtp = 'Waiting for SMS...';
    currentFullSms = '';
    notifyListeners();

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
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }
}
