import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppState extends ChangeNotifier {
  String _selectedServer = 'ZebraSMS'; // 'ZebraSMS' atau 'MKNetwork'
  String _apiKey = '';
  bool _useCustomApi = false;
  List<Map<String, dynamic>> _liveLogs = []; // Menyimpan history OTP sementara

  String get selectedServer => _selectedServer;
  String get apiKey => _apiKey;
  bool get useCustomApi => _useCustomApi;
  List<Map<String, dynamic>> get liveLogs => _liveLogs;

  // API Key Bawaan (Bisa Anda hardcode di sini atau tarik dari .env)
  final String defaultZebraKey = 'VX4DFSSCTML'; 
  final String defaultMkKey = 'b59d2a16e77eaa4075fc86aa'; 

  AppState() {
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedServer = prefs.getString('server') ?? 'ZebraSMS';
    _useCustomApi = prefs.getBool('useCustomApi') ?? false;
    _apiKey = prefs.getString('apiKey') ?? '';
    notifyListeners();
  }

  void setServer(String server) async {
    _selectedServer = server;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server', server);
    notifyListeners();
  }

  void setApiKey(String key, bool isCustom) async {
    _apiKey = key;
    _useCustomApi = isCustom;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('apiKey', key);
    await prefs.setBool('useCustomApi', isCustom);
    notifyListeners();
  }

  // Mengambil Key yang akan dipakai
  String getActiveApiKey() {
    if (_useCustomApi && _apiKey.isNotEmpty) return _apiKey;
    return _selectedServer == 'ZebraSMS' ? defaultZebraKey : defaultMkKey;
  }

  void addLog(String number, String otp, String server) {
    _liveLogs.insert(0, {
      'number': number,
      'otp': otp,
      'server': server,
      'time': DateTime.now().toString().substring(11, 19),
    });
    notifyListeners();
  }
}
