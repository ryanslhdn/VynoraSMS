import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import '../utils/constants.dart';

class OverlayWindow extends StatefulWidget {
  const OverlayWindow({super.key});
  @override
  State<OverlayWindow> createState() => _OverlayWindowState();
}

class _OverlayWindowState extends State<OverlayWindow> {
  String _server = 'ZebraSMS';
  String _platform = '';
  String _range = '';
  String _number = '—';
  String _otp = 'Waiting...';
  String _fullSms = '';
  bool _isLoading = false;
  List<dynamic> _platforms = [];
  
  final TextEditingController _rangeController = TextEditingController();
  Timer? _pollingTimer;

  String? _copiedIndicator; 
  String? _toastMessage;

  Offset _position = const Offset(100, 100);
  DateTime _lastDragTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    FlutterOverlayWindow.overlayListener.listen((event) {
      if (event != null && event is Map && event['type'] == 'init_overlay') {
        setState(() {
          _server = event["server"] ?? 'ZebraSMS';
          _platforms = event["platforms"] ?? [];
          _platform = event["selectedPlatform"] ?? '';
          _range = event["selectedRange"] ?? '';
          _rangeController.text = _range;
        });
        if (_server == 'ZebraSMS' && _platforms.isEmpty) {
          _fetchZebraPlatforms();
        }
      }
    });
  }

  // FUNGSI DRAG MANUAL DI HEADER
  void _onDragUpdate(DragUpdateDetails details) {
    _position += details.delta;
    final now = DateTime.now();
    if (now.difference(_lastDragTime).inMilliseconds >= 16) {
      _lastDragTime = now;
      FlutterOverlayWindow.moveOverlay(OverlayPosition(_position.dx, _position.dy));
    }
  }

  String get _apiKey => _server == 'ZebraSMS' ? AppConstants.defaultZebraApiKey : AppConstants.defaultMkApiKey;

  Future<void> _fetchZebraPlatforms() async {
    try {
      final res = await http.get(
        Uri.parse('https://api.zebrasms.com/api/v1/publicapi/liveaccess'),
        headers: {'MAuth': _apiKey},
      );
      final data = jsonDecode(res.body);
      if (data['meta']['code'] == 0) {
        setState(() {
          _platforms = List<Map<String, dynamic>>.from(data['data']['rows']);
          if (_platforms.isNotEmpty) {
            _platform = _platforms[0]['sender'];
            _range = _platforms[0]['ranges'][0];
            _rangeController.text = _range;
          }
        });
      }
    } catch (e) {
      debugPrint("Error fetch platforms: $e");
    }
  }

  Future<void> _getNumber() async {
    setState(() {
      _isLoading = true;
      _number = 'Meminta...';
      _otp = 'Waiting...';
      _fullSms = '';
    });
    
    _pollingTimer?.cancel();
    String rangeToUse = _rangeController.text.isNotEmpty ? _rangeController.text : _range;

    try {
      if (_server == 'ZebraSMS') {
        final res = await http.post(
          Uri.parse('https://api.zebrasms.com/api/v1/publicapi/getnum'),
          headers: {'MAuth': _apiKey, 'Content-Type': 'application/json'},
          body: jsonEncode({'range': rangeToUse}),
        );
        final data = jsonDecode(res.body);
        if (data['meta']['code'] == 0) {
          setState(() => _number = data['data']['rows'][0]['number']);
          _startPollingZebra();
        } else {
          setState(() => _number = 'Gagal ambil nomor');
        }
      } else {
        final res = await http.post(
          Uri.parse('https://v1mknetwork.com/api/v3/public/getnum/number'),
          headers: {'mknetwork-key': _apiKey, 'Content-Type': 'application/json'},
          body: jsonEncode({'range': rangeToUse}),
        );
        final data = jsonDecode(res.body);
        if (data['meta']['code'] == 200) {
          setState(() => _number = data['data']['number']);
          _startPollingMk(data['data']['request_id']);
        } else {
          setState(() => _number = 'Gagal ambil nomor');
        }
      }
    } catch (e) {
      setState(() => _number = 'Error koneksi');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _startPollingZebra() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
      try {
        final res = await http.get(
          Uri.parse('https://api.zebrasms.com/api/v1/publicapi/getupdate'),
          headers: {'MAuth': _apiKey},
        );
        final data = jsonDecode(res.body);
        if (data['data'] != null && data['data']['rows'].isNotEmpty) {
          final latest = data['data']['rows'][0];
          if (latest['number'] == _number) {
            _handleNewOtp(latest['message']);
            timer.cancel();
          }
        }
      } catch (e) { timer.cancel(); }
    });
  }

  void _startPollingMk(int requestId) {
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
      try {
        final res = await http.post(
          Uri.parse('https://v1mknetwork.com/api/v3/public/check/status'),
          headers: {'mknetwork-key': _apiKey, 'Content-Type': 'application/json'},
          body: jsonEncode({'request_ids': [requestId]}),
        );
        final data = jsonDecode(res.body);
        if (data['data'] != null && data['data']['results'].isNotEmpty) {
          final status = data['data']['results'][0];
          if (status['status'] == 'success' || status['status'] == 'multiple') {
            _handleNewOtp(status['full_sms']);
            timer.cancel();
          }
        }
      } catch (e) { timer.cancel(); }
    });
  }

  void _handleNewOtp(String fullMsg) {
    RegExp regExp = RegExp(r'\b\d{4,8}\b');
    Match? match = regExp.firstMatch(fullMsg);
    String extractedOtp = match != null ? match.group(0)! : fullMsg;

    setState(() {
      _otp = extractedOtp;
      _fullSms = fullMsg;
    });
    _copyToClipboard(extractedOtp, 'otp');
    HapticFeedback.heavyImpact(); 
  }

  Future<void> _copyToClipboard(String text, String type) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      
      setState(() {
        _copiedIndicator = type;
        _toastMessage = type == 'otp' ? 'OTP Tersalin' : 'Nomor Tersalin';
      });
      
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _copiedIndicator = null;
            _toastMessage = null;
          });
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _toastMessage = 'Gagal copy: $e');
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() => _toastMessage = null);
      });
    }
  }

  Widget _buildCopyButton(String value, String type) {
    bool isCopied = _copiedIndicator == type;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _copyToClipboard(value, type),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isCopied ? Colors.green.withOpacity(0.6) : Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          isCopied ? "✓" : "Copy",
          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: SizedBox(
        width: 340, 
        height: 520, 
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6134D6), Color(0xFF421C94)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white24, width: 1.5),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.6), blurRadius: 15)],
              ),
              child: Column(
                // KUNCI: Kita gunakan Column biasa tanpa Scroll agar pas di layar
                mainAxisSize: MainAxisSize.min,
                children: [
                  // DRAG HANDLE
                  GestureDetector(
                    onPanUpdate: _onDragUpdate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: const BoxDecoration(
                        color: Colors.white12,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.drag_indicator, color: Colors.white54, size: 16),
                              SizedBox(width: 6),
                              Text("VYNORA OTP", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                            ],
                          ),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              _pollingTimer?.cancel();
                              FlutterOverlayWindow.closeOverlay();
                            },
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                              child: const Icon(Icons.close, color: Colors.white, size: 14),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // KONTEN DENGAN PADDING YANG SANGAT KECIL AGAR MUAT SEMUA
                  Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // DROPDOWN SERVER
                        Container(
                          height: 35,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                          child: DropdownButton<String>(
                            value: _server,
                            isExpanded: true,
                            dropdownColor: const Color(0xFF421C94),
                            underline: const SizedBox(),
                            icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                            items: ['ZebraSMS', 'MKNetwork'].map((val) => DropdownMenuItem(value: val, child: Text(val))).toList(),
                            onChanged: (val) {
                              if (val != null && val != _server) {
                                setState(() => _server = val);
                                if (val == 'ZebraSMS') _fetchZebraPlatforms();
                              }
                            },
                          ),
                        ),
                        const SizedBox(height: 6),

                        // DROPDOWN PLATFORM
                        if (_server == 'ZebraSMS' && _platforms.isNotEmpty)
                          Container(
                            height: 35,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                            child: DropdownButton<String>(
                              value: _platform.isNotEmpty ? _platform : null,
                              isExpanded: true,
                              dropdownColor: const Color(0xFF421C94),
                              underline: const SizedBox(),
                              icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                              style: const TextStyle(color: Colors.white, fontSize: 12),
                              hint: const Text("Pilih Platform", style: TextStyle(color: Colors.white54, fontSize: 12)),
                              items: _platforms.map((p) => DropdownMenuItem<String>(
                                value: p['sender'].toString(),
                                child: Text(p['sender'].toString()),
                              )).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  final p = _platforms.firstWhere((element) => element['sender'] == val);
                                  setState(() {
                                    _platform = val;
                                    _range = p['ranges'][0];
                                    _rangeController.text = _range;
                                  });
                                }
                              },
                            ),
                          ),
                        const SizedBox(height: 6),

                        // INPUT RANGE
                        SizedBox(
                          height: 35,
                          child: TextField(
                            controller: _rangeController,
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                            cursorColor: Colors.white,
                            decoration: InputDecoration(
                              hintText: "Custom Range",
                              hintStyle: const TextStyle(color: Colors.white54, fontSize: 11),
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.1),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // TOMBOL GET NUMBER
                        SizedBox(
                          width: double.infinity,
                          height: 35,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF8E24AA),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: _isLoading ? null : _getNumber,
                            child: _isLoading 
                              ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                              : const Text("GET NUMBER", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8.0),
                          child: Divider(color: Colors.white24, height: 1),
                        ),

                        // NOMOR
                        const Text("YOUR NUMBER", style: TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text(_number, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold))),
                            _buildCopyButton(_number, 'number'),
                          ],
                        ),
                        const SizedBox(height: 8),
                        
                        // OTP
                        const Text("VERIFICATION CODE", style: TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text(_otp, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic))),
                            _buildCopyButton(_otp, 'otp'),
                          ],
                        ),
                        const SizedBox(height: 4),
                        
                        // FULL SMS (Hanya tampil jika ada, max 2 baris agar tidak makan tempat)
                        if (_fullSms.isNotEmpty)
                          Text(
                            _fullSms,
                            style: const TextStyle(color: Colors.white54, fontSize: 9),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        if (_fullSms.isEmpty)
                          const Text("Waiting for SMS...", style: TextStyle(color: Colors.white54, fontSize: 9)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // TOAST
            if (_toastMessage != null)
              Positioned(
                bottom: 12,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.greenAccent, width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle, color: Colors.greenAccent, size: 12),
                        const SizedBox(width: 4),
                        Text(_toastMessage!, style: const TextStyle(color: Colors.white, fontSize: 10)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
