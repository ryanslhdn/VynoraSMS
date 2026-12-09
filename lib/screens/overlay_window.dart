import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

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
  String _otp = 'Waiting fo...';
  String _fullSms = '';
  bool _isLoading = false;
  List<dynamic> _platforms = [];

  final TextEditingController _rangeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Dengarkan data dari aplikasi utama
    FlutterOverlayWindow.overlayListener.listen((event) {
      if (event != null && event is Map && event['type'] == 'update_ui') {
        setState(() {
          _server = event["server"] ?? 'ZebraSMS';
          _platforms = event["platforms"] ?? [];
          _platform = event["selectedPlatform"] ?? '';
          _range = event["selectedRange"] ?? '';
          _number = event["number"] ?? '—';
          _otp = event["otp"] ?? 'Waiting fo...';
          _fullSms = event["fullSms"] ?? '';
          _isLoading = event["isLoading"] ?? false;
          
          if (_range.isNotEmpty && _rangeController.text.isEmpty) {
            _rangeController.text = _range;
          }
        });
      }
    });
  }

  void _sendAction(Map<String, dynamic> action) {
    FlutterOverlayWindow.shareData(action);
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF7B1FA2), Color(0xFF5E35B1)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.6), blurRadius: 15)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("VYNORA OTP", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                GestureDetector(
                  onTap: () => FlutterOverlayWindow.closeOverlay(),
                  child: const Icon(Icons.close, color: Colors.white, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // DROPDOWN SERVER
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
              child: DropdownButton<String>(
                value: _server,
                isExpanded: true,
                dropdownColor: const Color(0xFF5E35B1),
                underline: const SizedBox(),
                style: const TextStyle(color: Colors.white, fontSize: 14),
                items: ['ZebraSMS', 'MKNetwork'].map((val) => DropdownMenuItem(value: val, child: Text(val))).toList(),
                onChanged: (val) {
                  if (val != null && val != _server) {
                    setState(() => _server = val);
                    _sendAction({"type": "action", "action": "change_server", "server": val});
                  }
                },
              ),
            ),
            const SizedBox(height: 8),

            // DROPDOWN PLATFORM (Hanya jika Zebra)
            if (_server == 'ZebraSMS' && _platforms.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                child: DropdownButton<String>(
                  value: _platform.isNotEmpty ? _platform : null,
                  isExpanded: true,
                  dropdownColor: const Color(0xFF5E35B1),
                  underline: const SizedBox(),
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  hint: const Text("Select Platform", style: TextStyle(color: Colors.white54)),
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
                      _sendAction({"type": "action", "action": "change_platform", "platform": val, "range": p['ranges'][0]});
                    }
                  },
                ),
              ),
            const SizedBox(height: 8),

            // INPUT RANGE
            TextField(
              controller: _rangeController,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: "Range (e.g. 23762XXX)",
                hintStyle: const TextStyle(color: Colors.white54, fontSize: 12),
                filled: true,
                fillColor: Colors.white.withOpacity(0.1),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
              ),
              onChanged: (val) => _range = val,
            ),
            const SizedBox(height: 8),

            // TOMBOL GET NUMBER
            SizedBox(
              width: double.infinity,
              height: 36,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8E24AA),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: _isLoading ? null : () {
                  _sendAction({"type": "action", "action": "get_number", "range": _rangeController.text});
                },
                child: _isLoading 
                  ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                  : const Text("GET NUMBER", style: TextStyle(fontSize: 12)),
              ),
            ),
            const Divider(color: Colors.white24, height: 20),

            // TAMPILAN NOMOR & OTP
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("YOUR NUMBER", style: TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold)),
                      Text(_number, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => _copyToClipboard(_number),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.3), borderRadius: BorderRadius.circular(6)),
                    child: const Text("Copy", style: TextStyle(color: Colors.white, fontSize: 10)),
                  ),
                )
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("VERIFICATION CODE", style: TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold)),
                      Text(_otp, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => _copyToClipboard(_otp),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.3), borderRadius: BorderRadius.circular(6)),
                    child: const Text("Copy", style: TextStyle(color: Colors.white, fontSize: 10)),
                  ),
                )
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _fullSms.isNotEmpty ? _fullSms : "Waiting for SMS...",
              style: const TextStyle(color: Colors.white54, fontSize: 10),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
