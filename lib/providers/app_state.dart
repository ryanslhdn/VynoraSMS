import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Untuk fitur Clipboard
import 'package:shared_preferences/shared_preferences.dart';
import '../models/otp_log.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';

class AppState extends ChangeNotifier {
  String selectedServer = 'ZebraSMS';
  bool useCustomApi = false;
  String customApiKey = '';
  
  String currentNumber = 'Belum ada nomor';
  String currentOtp = 'Waiting for SMS...';
  String currentFullSms = '';
  bool isLoading = false;
  List<OtpLog> liveLogs = [];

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
  }

  String get activeApiKey {
    if (useCustomApi && customApiKey.isNotEmpty) return customApiKey;
    return selectedServer == 'ZebraSMS' ? AppConstants.defaultZebraApiKey : AppConstants.defaultMkApiKey;
  }

  // FUNGSI AUTO COPY
  void _autoCopy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    // Notifikasi getar (opsional, jika di HP)
    // HapticFeedback.mediumImpact();
  }

  void requestNumber(String range) async {
    isLoading = true;
    currentNumber = 'Meminta nomor...';
    currentOtp = 'Waiting for SMS...';
    currentFullSms = '';
    _mkRequestId = null;
    notifyListeners();

    if (selectedServer == 'ZebraSMS') {
      final res = await ApiService.requestZebraNumber(activeApiKey, range);
      if (res != null && res['meta']['code'] == 0) {
        currentNumber = res['data']['rows'][0]['number'];
        _autoCopy(currentNumber); // AUTO COPY NOMOR
        startPolling();
      } else {
        currentNumber = 'Gagal ambil nomor';
      }
    } else {
      final res = await ApiService.requestMkNumber(activeApiKey, range);
      if (res != null && res['meta']['code'] == 200) {
        currentNumber = res['data']['number'];
        _mkRequestId = res['data']['request_id'];
        _autoCopy(currentNumber); // AUTO COPY NOMOR
        startPolling();
      } else {
        currentNumber = 'Gagal ambil nomor';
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
        if (res != null && res['data'] != null && res['data']['rows'].isNotEmpty) {
          final latest = res['data']['rows'][0];
          if (latest['number'] == currentNumber) {
            _handleNewOtp(latest['message']);
            timer.cancel();
          }
        }
      } else {
        if (_mkRequestId == null) return;
        final res = await ApiService.checkMkStatus(activeApiKey, _mkRequestId!);
        if (res != null && res['data'] != null && res['data']['results'].isNotEmpty) {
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
    // LOGIKA REGEX UNTUK MENGAMBIL ANGKA OTP SAJA (4-8 digit)
    // Contoh: "<#> 710642 is your Facebook code" -> Output: "710642"
    RegExp regExp = RegExp(r'\b\d{4,8}\b');
    Match? match = regExp.firstMatch(fullMessage);
    String extractedOtp = match != null ? match.group(0)! : fullMessage;

    currentOtp = extractedOtp;
    currentFullSms = fullMessage;
    
    _autoCopy(extractedOtp); // AUTO COPY OTP MURNI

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
