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
  Timer? _notifTimer;
  bool _isPolling = false;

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
        final n = activeNumbers[i];
        if (n.status == 'pending' &&
            n.timeLeft == Duration.zero &&
            !['Lamix', 'Nexor'].contains(n.server)) {
          activeNumbers[i] = n.copyWith(status: 'expired');
          needsUpdate = true;
        }
      }
      if (needsUpdate) {
        _saveSession();
        notifyListeners();
      } else if (activeNumbers.any((n) =>
          n.status == 'pending' && !['Lamix', 'Nexor'].contains(n.server))) {
        notifyListeners();
      }
    });
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    username = prefs.getString('username') ?? '';
    token = prefs.getString('token') ?? '';
    isAdmin = prefs.getBool('isAdmin') ?? false;
    isLoggedIn = token.isNotEmpty;

    avatarBase64 = prefs.getString('avatarBase64') ?? '';
    lastNotifClearTime = prefs.getInt('lastNotifClearTime') ?? 0;

    useCustomApi = prefs.getBool('useCustomApi') ?? false;
    customZebraKey = prefs.getString('customZebraKey') ?? '';
    customMkKey = prefs.getString('customMkKey') ?? '';
    customStexKey = prefs.getString('customStexKey') ?? '';

    selectedPlatform = prefs.getString('selectedPlatform') ?? '';
    selectedRange = prefs.getString('selectedRange') ?? '';
    selectedMkRange = prefs.getString('selectedMkRange') ?? '';
    selectedStexPlatform = prefs.getString('selectedStexPlatform') ?? '';
    selectedStexRange = prefs.getString('selectedStexRange') ?? '';

    final activeJson = prefs.getString('activeNumbers');
    if (activeJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(activeJson);
        activeNumbers = decoded.map((e) => ActiveNumber.fromJson(e)).toList();
      } catch (e) {
        activeNumbers = [];
      }
    }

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

    if (isLoggedIn) {
      await syncBackendNumbers();
      fetchNotifications();
      _startNotifPolling();
      startPolling();
      fetchPlatforms();
    }
  }

  void _startNotifPolling() {
    _notifTimer?.cancel();
    _notifTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (isLoggedIn) fetchNotifications();
    });
  }

  Future<void> updateAvatar(String base64String) async {
    avatarBase64 = base64String;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('avatarBase64', base64String);
    notifyListeners();
  }

  Future<void> syncBackendNumbers() async {
    try {
      final res = await ApiService.getActiveBackendNumbers(token);
      if (res == null) return;

      for (var item in res) {
        if (item is! Map) continue;
        final numStr = item['number']?.toString() ?? '';
        if (numStr.isEmpty) continue;

        final idx = activeNumbers.indexWhere((e) => e.number == numStr);
        if (idx == -1) {
          activeNumbers.insert(
            0,
            ActiveNumber(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              server: item['server']?.toString() == 'lamix' ? 'Lamix' : 'Nexor',
              number: numStr,
              range: 'Auto Pool',
              status: item['status']?.toString() ?? 'pending',
              otp: item['otp']?.toString() ?? '',
              fullSms: item['fullSms']?.toString() ?? '',
              expiresAt: DateTime.now().add(const Duration(days: 365)),
            ),
          );
        } else {
          activeNumbers[idx] = activeNumbers[idx].copyWith(
            status: item['status']?.toString() ?? activeNumbers[idx].status,
            otp: item['otp']?.toString() ?? activeNumbers[idx].otp,
            fullSms: item['fullSms']?.toString() ?? activeNumbers[idx].fullSms,
          );
        }
      }

      notifyListeners();
      _saveSession();
    } catch (e) {
      // ignore
    }
  }

  Future<void> _saveSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('username', username);
    await prefs.setString('token', token);
    await prefs.setBool('isAdmin', isAdmin);
    await prefs.setBool('useCustomApi', useCustomApi);
    await prefs.setString('customZebraKey', customZebraKey);
    await prefs.setString('customMkKey', customMkKey);
    await prefs.setString('customStexKey', customStexKey);
    await prefs.setString('selectedPlatform', selectedPlatform);
    await prefs.setString('selectedRange', selectedRange);
    await prefs.setString('selectedMkRange', selectedMkRange);
    await prefs.setString('selectedStexPlatform', selectedStexPlatform);
    await prefs.setString('selectedStexRange', selectedStexRange);
    await prefs.setString(
      'activeNumbers',
      jsonEncode(activeNumbers.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      'liveLogs',
      jsonEncode(liveLogs.map((e) => e.toJson()).toList()),
    );
    await prefs.setInt('lastNotifClearTime', lastNotifClearTime);
  }

  Future<String?> login(String user, String pass) async {
    loadingServer = 'auth';
    notifyListeners();

    final res = await ApiService.login(user, pass);

    loadingServer = null;

    if (res != null && res['token'] != null) {
      username = res['username']?.toString() ?? '';
      token = res['token']?.toString() ?? '';
      isAdmin = res['isAdmin'] ?? false;
      isLoggedIn = true;

      await _saveSession();
      notifyListeners();

      await syncBackendNumbers();
      fetchNotifications();
      _startNotifPolling();
      startPolling();
      fetchPlatforms();
      return null;
    }

    notifyListeners();
    return res?['error']?.toString() ?? 'Connection failed';
  }

  Future<String?> register(String user, String pass) async {
    loadingServer = 'auth';
    notifyListeners();

    final res = await ApiService.register(user, pass);

    loadingServer = null;

    if (res != null && res['token'] != null) {
      username = res['username']?.toString() ?? '';
      token = res['token']?.toString() ?? '';
      isAdmin = res['isAdmin'] ?? false;
      isLoggedIn = true;

      await _saveSession();
      notifyListeners();

      await syncBackendNumbers();
      fetchNotifications();
      _startNotifPolling();
      startPolling();
      fetchPlatforms();
      return null;
    }

    notifyListeners();
    return res?['error']?.toString() ?? 'Registration failed';
  }

  void logout() async {
    final prefs = await SharedPreferences.getInstance();
    final savedZebra = customZebraKey;
    final savedMk = customMkKey;
    final savedStex = customStexKey;
    final savedUseCustom = useCustomApi;

    await prefs.clear();

    useCustomApi = savedUseCustom;
    customZebraKey = savedZebra;
    customMkKey = savedMk;
    customStexKey = savedStex;

    isLoggedIn = false;
    isAdmin = false;
    username = '';
    token = '';
    avatarBase64 = '';
    activeNumbers.clear();
    liveLogs.clear();
    notifications.clear();
    lastNotifClearTime = 0;

    _pollingTimer?.cancel();
    _notifTimer?.cancel();
    notifyListeners();
    _saveSession();
  }

  Future<void> fetchNotifications() async {
    final notifs = await ApiService.getNotifications();
    if (notifs == null) return;

    final filtered = <String>[];
    for (final n in notifs) {
      int time = 0;
      String msg = '';

      if (n is Map) {
        time = int.tryParse(n['time']?.toString() ?? '0') ?? 0;
        msg = n['message']?.toString() ?? '';
      } else if (n is String) {
        msg = n;
      }

      if (time > lastNotifClearTime && msg.isNotEmpty) {
        filtered.add(msg);
      }
    }

    notifications = filtered;
    notifyListeners();
  }

  Future<void> clearNotifications() async {
    lastNotifClearTime = DateTime.now().millisecondsSinceEpoch;
    notifications.clear();
    await _saveSession();
    notifyListeners();
  }

  Future<String?> adminSync(String type) async {
    if (!isAdmin) return 'ERROR: Not admin';
    return await ApiService.adminSync(type);
  }

  Future<String?> adminClear(String type) async {
    if (!isAdmin) return 'ERROR: Not admin';
    return await ApiService.adminClear(type);
  }

  Future<String?> adminDeleteUser(String username) async {
    if (!isAdmin) return 'ERROR: Not admin';
    return await ApiService.deleteUser(username);
  }

  Future<bool> sendBroadcast(String msg) async {
    if (!isAdmin) return false;
    return await ApiService.sendBroadcast(msg);
  }

  void updateApiSettings(bool isCustom, String zKey, String mKey, String sKey) async {
    useCustomApi = isCustom;
    customZebraKey = zKey;
    customMkKey = mKey;
    customStexKey = sKey;
    await _saveSession();
    notifyListeners();
    fetchPlatforms();
  }

  void switchServer(String server) async {
    selectedServer = server;
    notifyListeners();
    if (['ZebraSMS', 'MKNetwork', 'StexSMS'].contains(server)) {
      fetchPlatforms();
    }
  }

  Future<void> fetchPlatforms() async {
    if (selectedServer == 'Lamix' || selectedServer == 'Nexor') return;

    if (selectedServer == 'ZebraSMS') {
      mkRanges.clear();
      stexRanges.clear();
      final res = await ApiService.getZebraLiveAccess(_zebraKey);
      if (res != null && res['meta'] != null && res['meta']['code'] == 0) {
        final rows = res['data']?['rows'];
        if (rows is List) {
          platforms = rows.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        } else {
          platforms.clear();
        }
        if (platforms.isNotEmpty) {
          final exists = platforms.any((p) => p['sender'].toString() == selectedPlatform);
          if (!exists || selectedPlatform.isEmpty) {
            selectedPlatform = platforms[0]['sender'].toString();
          }
          final p = platforms.firstWhere(
            (e) => e['sender'].toString() == selectedPlatform,
            orElse: () => platforms[0],
          );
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
    } else if (selectedServer == 'MKNetwork') {
      platforms.clear();
      stexRanges.clear();
      isMkLoading = true;
      mkError = '';
      mkRanges.clear();
      selectedMkRange = '';
      notifyListeners();

      final res = await ApiService.getMkAccessList(_mkKey);
      isMkLoading = false;

      if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
        final data = res['data'];
        List<Map<String, dynamic>> parsed = [];
        if (data is Map && data['items'] is List) {
          parsed = (data['items'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        } else if (data is List) {
          parsed = data
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
        for (var item in parsed) {
          if (item['phone_range'] != null) {
            item['range'] = item['phone_range'];
          }
        }
        mkRanges = parsed;
        if (mkRanges.isNotEmpty) {
          selectedMkRange = mkRanges[0]['range'].toString();
        }
      } else {
        mkError = 'Failed to load MK ranges';
      }
    } else if (selectedServer == 'StexSMS') {
      platforms.clear();
      mkRanges.clear();
      isStexLoading = true;
      stexError = '';
      stexRanges.clear();
      selectedStexRange = '';
      selectedStexPlatform = '';
      notifyListeners();

      final res = await ApiService.getStexLiveAccess(_stexKey);
      isStexLoading = false;

      if (res != null && res['meta'] != null && res['meta']['code'] == 200) {
        final services = res['data']?['services'];
        if (services is List) {
          for (var srv in services) {
            if (srv is! Map) continue;
            final sid = srv['sid']?.toString() ?? '';
            final ranges = srv['ranges'];
            if (ranges is List) {
              for (var r in ranges) {
                stexRanges.add({'sid': sid, 'range': r.toString()});
              }
            }
          }
        }
        if (stexRanges.isNotEmpty) {
          selectedStexPlatform = stexRanges[0]['sid'].toString();
          selectedStexRange = stexRanges[0]['range'].toString();
        }
      } else {
        stexError = 'Failed to load Stex ranges';
      }
    }

    notifyListeners();
  }

  Future<String?> requestNumber(String customRange) async {
    loadingServer = selectedServer;
    notifyListeners();
    String? errorMsg;

    try {
      if (selectedServer == 'Lamix' || selectedServer == 'Nexor') {
        if (token.isEmpty) return 'Not logged in';
        final res = await ApiService.getBackendNumber(
          token,
          selectedServer.toLowerCase(),
        );

        if (res != null && res['number'] != null) {
          final numStr = res['number'].toString();
          activeNumbers.insert(
            0,
            ActiveNumber(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              server: selectedServer,
              number: numStr,
              range: 'Auto Pool',
              status: 'pending',
              expiresAt: DateTime.now().add(const Duration(days: 365)),
            ),
          );
          Clipboard.setData(ClipboardData(text: numStr));
          startPolling();
        } else if (res != null && res['error'] != null) {
          errorMsg = res['error'].toString();
        } else {
          errorMsg = 'Unknown error occurred.';
        }
      } else {
        String rangeToUse = customRange.isNotEmpty
            ? customRange
            : (selectedServer == 'ZebraSMS'
                ? selectedRange
                : (selectedServer == 'MKNetwork'
                    ? selectedMkRange
                    : selectedStexRange.replaceAll('XXX', '')));

        if (selectedServer == 'StexSMS') {
          rangeToUse = rangeToUse.replaceAll('XXX', '').trim();
        }

        if (rangeToUse.isEmpty) {
          loadingServer = null;
          notifyListeners();
          return 'Range cannot be empty';
        }

        if (selectedServer == 'ZebraSMS') {
          final res = await ApiService.requestZebraNumber(_zebraKey, rangeToUse);
          if (res != null &&
              res['meta'] != null &&
              res['meta']['code'] == 0 &&
              res['data']?['rows'] is List &&
              (res['data']['rows'] as List).isNotEmpty) {
            final row = res['data']['rows'][0];
            final numStr = row['number'].toString();
            activeNumbers.insert(
              0,
              ActiveNumber(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                server: 'ZebraSMS',
                number: numStr,
                range: rangeToUse,
                status: 'pending',
                expiresAt: DateTime.now().add(const Duration(minutes: 20)),
              ),
            );
            Clipboard.setData(ClipboardData(text: numStr));
            startPolling();
          } else {
            errorMsg = 'Failed to get Zebra number';
          }
        } else if (selectedServer == 'MKNetwork') {
          final res = await ApiService.requestMkNumber(_mkKey, rangeToUse);
          if (res != null &&
              res['meta'] != null &&
              res['meta']['code'] == 200 &&
              res['data'] != null) {
            final data = res['data'];
            final numStr = data['number'].toString();
            activeNumbers.insert(
              0,
              ActiveNumber(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                server: 'MKNetwork',
                number: numStr,
                range: rangeToUse,
                status: 'pending',
                expiresAt: DateTime.now()
                    .add(Duration(seconds: data['seconds_remaining'] ?? 900)),
                requestId: data['request_id'],
              ),
            );
            Clipboard.setData(ClipboardData(text: numStr));
            startPolling();
          } else {
            errorMsg = 'Failed to get MK number';
          }
        } else if (selectedServer == 'StexSMS') {
          final res = await ApiService.requestStexNumber(_stexKey, rangeToUse);
          if (res != null &&
              res['meta'] != null &&
              res['meta']['code'] == 200 &&
              res['data'] != null) {
            final data = res['data'];
            final numStr = data['full_number'].toString();
            activeNumbers.insert(
              0,
              ActiveNumber(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                server: 'StexSMS',
                number: numStr,
                range: rangeToUse,
                status: 'pending',
                expiresAt: DateTime.now().add(const Duration(minutes: 20)),
              ),
            );
            Clipboard.setData(ClipboardData(text: numStr));
            startPolling();
          } else {
            errorMsg = 'Failed to get Stex number';
          }
        }
      }
    } catch (e) {
      errorMsg = 'System Error: ${e.toString()}';
    } finally {
      loadingServer = null;
      notifyListeners();
      _saveSession();
    }

    return errorMsg;
  }

  void startPolling() {
    final hasPending = activeNumbers.any((n) => n.status == 'pending');
    if (!hasPending) return;

    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 6), (timer) async {
      if (_isPolling) return;
      _isPolling = true;

      try {
        if (isLoggedIn &&
            activeNumbers.any((n) =>
                ['Lamix', 'Nexor'].contains(n.server) &&
                n.status == 'pending')) {
          final backendRes = await ApiService.checkBackendOtp(token);
          if (backendRes != null) {
            for (var r in backendRes) {
              if (r is! Map) continue;
              final numStr = r['number']?.toString() ?? '';
              if (numStr.isEmpty) continue;

              final idx = activeNumbers.indexWhere((n) =>
                  n.number == numStr &&
                  n.status == 'pending' &&
                  ['Lamix', 'Nexor'].contains(n.server));

              if (idx != -1) {
                final status = r['status']?.toString() ?? '';
                if (status == 'success' || status == 'multiple') {
                  final otp = r['otp']?.toString() ?? '';
                  if (otp.isNotEmpty) {
                    final full = r['fullSms']?.toString() ?? '';
                    activeNumbers[idx] = activeNumbers[idx].copyWith(
                      status: 'success',
                      otp: otp,
                      fullSms: full,
                    );
                    _addLiveLog(
                      numStr,
                      otp,
                      full,
                      activeNumbers[idx].server,
                    );
                    Clipboard.setData(ClipboardData(text: otp));
                  }
                } else if (status == 'expired') {
                  activeNumbers[idx] =
                      activeNumbers[idx].copyWith(status: 'expired');
                }
              }
            }
          }
        }

        final zebraPending = activeNumbers
            .where((n) => n.server == 'ZebraSMS' && n.status == 'pending')
            .toList();
        if (zebraPending.isNotEmpty) {
          final res = await ApiService.checkZebraUpdates(_zebraKey);
          if (res != null && res['data']?['rows'] is List) {
            for (var row in res['data']['rows'] as List) {
              if (row is! Map) continue;
              final rowNum = row['number']?.toString() ?? '';
              final idx = activeNumbers.indexWhere(
                (n) => n.number == rowNum && n.status == 'pending',
              );
              if (idx != -1) {
                final otp = _extractOtp(row['message']?.toString() ?? '');
                activeNumbers[idx] = activeNumbers[idx].copyWith(
                  status: 'success',
                  otp: otp,
                  fullSms: row['message']?.toString() ?? '',
                );
                _addLiveLog(
                  rowNum,
                  otp,
                  row['message']?.toString() ?? '',
                  'ZebraSMS',
                );
                Clipboard.setData(ClipboardData(text: otp));
              }
            }
          }
        }

        final mkPending = activeNumbers
            .where((n) =>
                n.server == 'MKNetwork' &&
                n.status == 'pending' &&
                n.requestId != null)
            .toList();
        if (mkPending.isNotEmpty) {
          final ids = mkPending.map((e) => e.requestId!).toList();
          final res = await ApiService.checkMkStatus(_mkKey, ids);
          if (res != null && res['data']?['results'] is List) {
            for (var r in res['data']['results'] as List) {
              if (r is! Map) continue;
              if (r['status'] == 'success' || r['status'] == 'multiple') {
                final idx = activeNumbers.indexWhere(
                  (n) => n.requestId == r['request_id'] && n.status == 'pending',
                );
                if (idx != -1) {
                  final otp = _extractOtp(r['full_sms']?.toString() ?? '');
                  activeNumbers[idx] = activeNumbers[idx].copyWith(
                    status: 'success',
                    otp: otp,
                    fullSms: r['full_sms']?.toString() ?? '',
                  );
                  _addLiveLog(
                    r['number']?.toString() ?? '',
                    otp,
                    r['full_sms']?.toString() ?? '',
                    'MKNetwork',
                  );
                  Clipboard.setData(ClipboardData(text: otp));
                }
              }
            }
          }
        }

        final stexPending = activeNumbers
            .where((n) => n.server == 'StexSMS' && n.status == 'pending')
            .toList();
        if (stexPending.isNotEmpty) {
          final res = await ApiService.checkStexOtp(_stexKey);
          if (res != null &&
              res['meta'] != null &&
              res['meta']['code'] == 200 &&
              res['data']?['otps'] is List) {
            for (var o in res['data']['otps'] as List) {
              if (o is! Map) continue;
              final num = o['number']?.toString();
              final cleanNum =
                  num != null && !num.startsWith('+') ? '+$num' : num;
              final idx = activeNumbers.indexWhere(
                (n) =>
                    (n.number == cleanNum || n.number == num) &&
                    n.status == 'pending',
              );
              if (idx != -1) {
                final msg = o['message']?.toString() ?? '';
                final otp = _extractOtp(msg);
                activeNumbers[idx] = activeNumbers[idx].copyWith(
                  status: 'success',
                  otp: otp,
                  fullSms: msg,
                );
                _addLiveLog(num ?? '', otp, msg, 'StexSMS');
                Clipboard.setData(ClipboardData(text: otp));
              }
            }
          }
        }

        final anyPending = activeNumbers.any((n) => n.status == 'pending');
        if (!anyPending) {
          timer.cancel();
        }

        notifyListeners();
        _saveSession();
      } catch (e) {
        // prevent unhandled async error
      } finally {
        _isPolling = false;
      }
    });
  }

  String _extractOtp(String msg) =>
      RegExp(r'\b\d{4,8}\b').firstMatch(msg)?.group(0) ?? msg;

  void _addLiveLog(String number, String otp, String fullMsg, String server) {
    if (liveLogs.isNotEmpty &&
        liveLogs[0].pureOtp == otp &&
        liveLogs[0].server == server &&
        liveLogs[0].number == number) {
      return;
    }
    liveLogs.insert(
      0,
      OtpLog(
        number: number,
        pureOtp: otp,
        fullSms: fullMsg,
        server: server,
        time: DateTime.now().toString().substring(11, 19),
      ),
    );
  }

  void deleteActiveNumber(String id) async {
    final index = activeNumbers.indexWhere((e) => e.id == id);
    if (index == -1) return;

    final num = activeNumbers[index].number;
    final isBackend = ['Lamix', 'Nexor'].contains(activeNumbers[index].server);

    activeNumbers.removeAt(index);
    notifyListeners();

    if (isBackend) {
      await ApiService.deleteBackendNumber(token, num);
    }
    _saveSession();
  }

  void clearActiveNumbers() async {
    final numbersToClear =
        activeNumbers.where((e) => e.server == selectedServer).toList();
    activeNumbers.removeWhere((e) => e.server == selectedServer);
    notifyListeners();
    _saveSession();

    if (['Lamix', 'Nexor'].contains(selectedServer)) {
      for (var n in numbersToClear) {
        await ApiService.deleteBackendNumber(token, n.number);
      }
    }
  }

  void clearLogs() {
    liveLogs.clear();
    notifyListeners();
    _saveSession();
  }

  void setZebraPlatform(String platform) {
    selectedPlatform = platform;
    final p = platforms.firstWhere(
      (e) => e['sender'].toString() == platform,
      orElse: () => platforms.isNotEmpty ? platforms[0] : <String, dynamic>{},
    );
    if (p.isNotEmpty) {
      final ranges = p['ranges'];
      selectedRange =
          (ranges is List && ranges.isNotEmpty) ? ranges[0].toString() : '';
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

  void setStexPlatform(String platform, String range) {
    selectedStexPlatform = platform;
    selectedStexRange = range;
    notifyListeners();
    _saveSession();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _tickerTimer?.cancel();
    _notifTimer?.cancel();
    super.dispose();
  }
}
