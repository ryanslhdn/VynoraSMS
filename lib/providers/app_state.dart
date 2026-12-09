import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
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

  List<Map<String, dynamic>> platforms = [];
  String selectedPlatform = '';
  String selectedRange = '';

  Timer? _pollingTimer;
  int? _mkRequestId;

  AppState() {
    _loadSettings();
    _listenToOverlayActions(); // Mulai dengarkan perintah dari Floating Window
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    selectedServer = prefs.getString('server') ?? 'ZebraSMS';
    useCustomApi = prefs.getBool('useCustomApi') ?? false;
    customApiKey = prefs.getString('customApiKey') ?? '';
    notifyListeners();
    fetchPlatforms();
  }

  void _listenToOverlayActions() {
    FlutterOverlayWindow.overlayListener.listen((event) {
      if (event != null && event is Map && event['type'] == 'action') {
        if (event['action'] == 'get_number') {
          requestNumber(event['range']);
        } else if (event['action'] == 'change_server') {
          updateSettings(event['server'], useCustomApi, customApiKey);
        } else if (event['action'] == 'change_platform') {
          setPlatform(event['platform'], event['range']);
        }
      }
    });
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
    _updateOverlay();
  }

  String get activeApiKey {
    if (useCustomApi && customApiKey.isNotEmpty) return customApiKey;
    return selectedServer == 'ZebraSMS' ? AppConstants.defaultZebraApiKey : AppConstants.defaultMkApiKey;
  }

  void fetchPlatforms() async {
    if (selectedServer == 'ZebraSMS') {
      final res = await ApiService.getZebraLiveAccess(activeApiKey);
      if (res != null && res['meta']['code'] == 0) {
        platforms = List<Map<String, dynamic>>.from(res['data']['rows']);
        if (platforms.isNotEmpty) {
          selectedPlatform = platforms[0]['sender'];
          selectedRange = platforms[0]['ranges'][0];
        }
        notifyListeners();
        _updateOverlay();
      }
    } else {
      platforms.clear();
      selectedPlatform = '';
      selectedRange = '';
      notifyListeners();
      _updateOverlay();
    }
  }

  void setPlatform(String platform, String range) {
    selectedPlatform = platform;
    selectedRange = range;
    notifyListeners();
    _updateOverlay();
  }

  void _autoCopy(String text) {
    Clipboard.setData(ClipboardData(text: text));
  }

  // KIRIM DATA TERBARU KE FLOATING WINDOW
  void _updateOverlay() async {
    if (await FlutterOverlayWindow.isActive()) {
      FlutterOverlayWindow.shareData({
        "type": "update_ui",
        "server": selectedServer,
        "platforms": platforms,
        "selectedPlatform": selectedPlatform,
        "selectedRange": selectedRange,
        "number": currentNumber,
        "otp": currentOtp,
        "fullSms": currentFullSms,
        "isLoading": isLoading
      });
    }
  }

  void requestNumber(String customRange) async {
    isLoading = true;
    currentNumber = 'Meminta nomor...';
    currentOtp = 'Waiting for SMS...';
    currentFullSms = '';
    _updateOverlay();
    _mkRequestId = null;
    notifyListeners();

    String rangeToUse = (selectedServer == 'ZebraSMS' && selectedRange.isNotEmpty) 
        ? selectedRange : customRange;

    if (selectedServer == 'ZebraSMS') {
      final res = await ApiService.requestZebraNumber(activeApiKey, rangeToUse);
      if (res != null && res['meta']['code'] == 0) {
        currentNumber = res['data']['rows'][0]['number'];
        _autoCopy(currentNumber);
        startPolling();
      } else {
        currentNumber = 'Gagal ambil nomor';
      }
    } else {
      final res = await ApiService.requestMkNumber(activeApiKey, rangeToUse);
      if (res != null && res['meta']['code'] == 200) {
        currentNumber = res['data']['number'];
        _mkRequestId = res['data']['request_id'];
        _autoCopy(currentNumber);
        startPolling();
      } else {
        currentNumber = 'Gagal ambil nomor';
      }
    }
    isLoading = false;
    _updateOverlay();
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
    RegExp regExp = RegExp(r'\b\d{4,8}\b');
    Match? match = regExp.firstMatch(fullMessage);
    String extractedOtp = match != null ? match.group(0)! : fullMessage;

    currentOtp = extractedOtp;
    currentFullSms = fullMessage;
    _autoCopy(extractedOtp);

    liveLogs.insert(0, OtpLog(
      number: currentNumber,
      pureOtp: extractedOtp,
      fullSms: fullMessage,
      server: selectedServer,
      time: DateTime.now().toString().substring(11, 19),
    ));
    
    _updateOverlay(); 
    notifyListeners();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }
}
