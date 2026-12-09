import 'dart:async';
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
    if (useCustomApi && customApiKey.isNotEmpty) return customApiKey;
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
      } else if (res['meta'] != null && res['meta']['code'] == 200) {
        final items = res['data']?['items'];
        if (items is List && items.isNotEmpty) {
          mkRanges = List<Map<String, dynamic>>.from(items);
          debugPrint('MK loaded ${mkRanges.length} items, first: ${mkRanges[0]}');
          
          // Cari yang punya range valid
          final valid = mkRanges.where((r) => r['range'] != null && r['range'].toString().isNotEmpty).toList();
          if (valid.isNotEmpty) {
            selectedMkRange = valid[0]['range'].toString();
            mkError = '';
          } else {
            // Ada data tapi formatnya aneh
            mkError = 'Invalid data format from API. First item keys: ${mkRanges[0].keys.join(",")}';
          }
        } else {
          mkError = 'API returned empty items list';
        }
      } else {
        final code = res['meta']?['code'];
        final msg = res['message']?.toString() ?? '';
        if (code == 401 || code == 403) {
          mkError = 'API key invalid or expired. Please set your real MK API key in Settings.';
        } else {
          mkError = msg.isNotEmpty ? msg : 'Failed to load (code: $code)';
        }
      }
    }
    notifyListeners();
  }

  void setZebraPlatform(String platform) {
    selectedPlatform = platform;
    // Auto-select first range of new platform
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
