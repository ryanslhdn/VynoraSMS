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
  
  Offset _position = const Offset(0, 0);

  @override
  void initState() {
    super.initState();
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

  Future<void> _copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
  }

  void _onDragUpdate(DragUpdateDetails details) {
    _position += details.delta;
    // PERBAIKAN: Hapus .toInt() karena parameter yang diminta adalah double
    FlutterOverlayWindow.moveOverlay(OverlayPosition(_position.dx, _position.dy));
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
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
                    InkWell(
                      onTap: () => FlutterOverlayWindow.closeOverlay(),
                      borderRadius: BorderRadius.circular(20),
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

            // KONTEN
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // DROPDOWN SERVER
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                      child: DropdownButton<String>(
                        value: _server,
                        isExpanded: true,
                        dropdownColor: const Color(0xFF421C94),
                        underline: const SizedBox(),
                        icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                        style: const TextStyle(color: Colors.white, fontSize: 13),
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

                    // DROPDOWN PLATFORM
                    if (_server == 'ZebraSMS' && _platforms.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                        child: DropdownButton<String>(
                          value: _platform.isNotEmpty ? _platform : null,
                          isExpanded: true,
                          dropdownColor: const Color(0xFF421C94),
                          underline: const SizedBox(),
                          icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          hint: const Text("Pilih Platform", style: TextStyle(color: Colors.white54, fontSize: 13)),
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
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      cursorColor: Colors.white,
                      keyboardType: TextInputType.text,
                      decoration: InputDecoration(
                        hintText: "Custom Range (e.g. 23762XXX)",
                        hintStyle: const TextStyle(color: Colors.white54, fontSize: 12),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.1),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                      onChanged: (val) => _range = val,
                    ),
                    const SizedBox(height: 12),

                    // TOMBOL GET NUMBER
                    SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF8E24AA),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: _isLoading ? null : () {
                          // Set loading langsung di UI lokal
                          setState(() => _isLoading = true);
                          _sendAction({"type": "action", "action": "get_number", "range": _rangeController.text});
                        },
                        child: _isLoading 
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                          : const Text("GET NUMBER", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10.0),
                      child: Divider(color: Colors.white24, height: 1),
                    ),

                    // NOMOR
                    const Text("YOUR NUMBER", style: TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text(_number, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))),
                        InkWell(
                          onTap: () => _copyToClipboard(_number),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                            child: const Text("Copy", style: TextStyle(color: Colors.white, fontSize: 10)),
                          ),
                        )
                      ],
                    ),
                    const SizedBox(height: 12),
                    
                    // OTP
                    const Text("VERIFICATION CODE", style: TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text(_otp, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic))),
                        InkWell(
                          onTap: () => _copyToClipboard(_otp),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                            child: const Text("Copy", style: TextStyle(color: Colors.white, fontSize: 10)),
                          ),
                        )
                      ],
                    ),
                    const SizedBox(height: 6),
                    
                    // FULL SMS
                    Text(
                      _fullSms.isNotEmpty ? _fullSms : "Waiting for SMS...",
                      style: const TextStyle(color: Colors.white54, fontSize: 10),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
