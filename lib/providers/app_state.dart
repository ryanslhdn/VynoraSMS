import 'dart:async';
import 'package:flutter/material.dart';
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
  bool isLoading = false;
  List<OtpLog> liveLogs = [];

  // State untuk Polling
  Timer? _pollingTimer;
  int? _mkRequestId; // Untuk MK Network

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

  void requestNumber(String range) async {
    isLoading = true;
    currentNumber = 'Meminta nomor...';
    currentOtp = 'Waiting...';
    _mkRequestId = null;
    notifyListeners();

    if (selectedServer == 'ZebraSMS') {
      final res = await ApiService.requestZebraNumber(activeApiKey, range);
      if (res != null && res['meta']['code'] == 0) {
        currentNumber = res['data']['rows'][0]['number'];
        startPolling();
      } else {
        currentNumber = 'Gagal ambil nomor';
      }
    } else {
      final res = await ApiService.requestMkNumber(activeApiKey, range);
      if (res != null && res['meta']['code'] == 200) {
        currentNumber = res['data']['number'];
        _mkRequestId = res['data']['request_id'];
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
            timer.cancel(); // Stop jika sudah dapat
          }
        }
      } else {
        if (_mkRequestId == null) return;
        final res = await ApiService.checkMkStatus(activeApiKey, _mkRequestId!);
        if (res != null && res['data'] != null && res['data']['results'].isNotEmpty) {
          final status = res['data']['results'][0];
          if (status['status'] == 'success' || status['status'] == 'multiple') {
            _handleNewOtp(status['otp_code']);
            timer.cancel();
          }
        }
      }
    });
  }

  void _handleNewOtp(String otp) {
    currentOtp = otp;
    liveLogs.insert(0, OtpLog(
      number: currentNumber,
      otp: otp,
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
