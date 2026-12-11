import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/otp_log.dart';
import '../services/api_service.dart';

class AppState extends ChangeNotifier {
  String username = '';
  String token = '';
  bool isLoggedIn = false;
  
  String selectedServer = 'Lamix'; // 'Lamix' atau 'Nexor'
  bool isLoading = false;
  
  List<Map<String, dynamic>> activeNumbers = []; // Format: {number, status, otp, fullSms}
  List<OtpLog> liveLogs = [];
  List<String> notifications = [];

  Timer? _pollingTimer;

  AppState() {
    _loadSession();
  }

  Future<void> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    username = prefs.getString('username') ?? '';
    token = prefs.getString('token') ?? '';
    isLoggedIn = token.isNotEmpty;
    notifyListeners();
    
    if (isLoggedIn) {
      _startPolling();
      _fetchNotifications();
    }
  }

  Future<bool> login(String user) async {
    final res = await ApiService.login(user);
    if (res != null && res['token'] != null) {
      username = res['username'];
      token = res['token'];
      isLoggedIn = true;
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('username', username);
      await prefs.setString('token', token);
      
      notifyListeners();
      _startPolling();
      _fetchNotifications();
      return true;
    }
    return false;
  }

  void logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    isLoggedIn = false;
    username = '';
    token = '';
    activeNumbers.clear();
    notifyListeners();
  }

  void setServer(String server) {
    selectedServer = server;
    notifyListeners();
  }

  Future<void> getNumber() async {
    if (!isLoggedIn) return;
    isLoading = true;
    notifyListeners();

    final res = await ApiService.getNumber(token, selectedServer.toLowerCase());
    
    if (res != null && res['number'] != null) {
      activeNumbers.insert(0, {
        'number': res['number'],
        'status': 'pending',
        'otp': '',
        'fullSms': '',
      });
      Clipboard.setData(ClipboardData(text: res['number']));
    } else {
      // Handle error (No numbers in pool)
    }
    
    isLoading = false;
    notifyListeners();
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (!isLoggedIn) return;
      
      final results = await ApiService.checkOtp(token);
      if (results != null) {
        for (var res in results) {
          final number = res['number'];
          final idx = activeNumbers.indexWhere((e) => e['number'] == number);
          
          if (idx != -1) {
            // Update status
            activeNumbers[idx]['status'] = res['status'];
            if (res['status'] == 'success') {
              final otp = res['otp'];
              activeNumbers[idx]['otp'] = otp;
              activeNumbers[idx]['fullSms'] = res['fullSms'];
              
              // Cek jika OTP ini belum masuk log
              if (!liveLogs.any((l) => l.number == number && l.pureOtp == otp)) {
                liveLogs.insert(0, OtpLog(
                  number: number,
                  pureOtp: otp,
                  fullSms: res['fullSms'] ?? '',
                  server: selectedServer,
                  time: DateTime.now().toString().substring(11, 19),
                ));
                Clipboard.setData(ClipboardData(text: otp)); // Auto copy
              }
            }
          }
        }
        notifyListeners();
      }
    });
  }

  Future<void> _fetchNotifications() async {
    final notifs = await ApiService.getNotifications();
    if (notifs != null) {
      notifications = notifs.map((n) => n['message'].toString()).toList();
      notifyListeners();
    }
  }

  void deleteActiveNumber(int index) {
    activeNumbers.removeAt(index);
    notifyListeners();
  }

  void clearLogs() {
    liveLogs.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }
}
