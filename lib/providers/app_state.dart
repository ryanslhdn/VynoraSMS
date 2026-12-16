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
  String username = '';
  String token = '';
  bool isLoggedIn = false;
  bool isAdmin = false;

  String avatarBase64 = '';

  String selectedServer = 'ZebraSMS';
  bool useCustomApi = false;
  String customZebraKey = '';
  String customMkKey = '';
  String customStexKey = '';

  List<String> notifications = [];
  int lastNotifClearTime = 0;

  String? loadingServer;

  List<OtpLog> liveLogs = [];
  List<ActiveNumber> activeNumbers = [];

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

  Timer? _pollingTimer;
  Timer? _tickerTimer;
  bool _isPolling = false;

  // API keys per server (fix bug polling pakai key salah)
  String get _zebraKey => (useCustomApi && customZebraKey.isNotEmpty)
      ? customZebraKey.trim()
      : AppConstants.defaultZebraApiKey;

  String get _mkKey => (useCustomApi && customMkKey.isNotEmpty)
      ? customMkKey.trim()
      : AppConstants.defaultMkApiKey;

  String get _stexKey => (useCustomApi && customStexKey.isNotEmpty)
      ? customStexKey.trim()
      : AppConstants.defaultStexApiKey;

  String get activeApiKey {
    if (selectedServer == 'ZebraSMS') return _zebraKey;
    if (selectedServer == 'MKNetwork') return _mkKey;
    if (selectedServer == 'StexSMS') return _stexKey;
    return '';
  }

  AppState() {
    _loadSettings();
    _startTicker();
  }

  void _startTicker() {
    _tickerTimer?.cancel();
    _tickerTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      bool needsUpdate = false;
      for (int i = 0; i < activeNumbers.length; i++) {
        final n
