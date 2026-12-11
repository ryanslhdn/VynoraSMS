import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../models/active_number.dart';
import '../utils/theme.dart';
import 'settings_screen.dart';
import 'admin_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _rangeController = TextEditingController();

  @override
  void dispose() {
    _rangeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final hp = MediaQuery.of(context).size.width < 360 ? 12.0 : 20.0;
    final maxWidth = MediaQuery.of(context).size.width >= 600 ? 560.0 : double.infinity;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF130A26), Color(0xFF0A0518), Color(0xFF05020D)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: hp, vertical: 16),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(context, appState),
                    const SizedBox(height: 20),
                    _buildServerSelector(appState),
                    const SizedBox(height: 20),
                    
                    if (['ZebraSMS', 'MKNetwork', 'StexSMS'].contains(appState.selectedServer)) ...[
                      if (appState.selectedServer == 'ZebraSMS') _buildZebraSenderField(appState),
                      if (appState.selectedServer == 'ZebraSMS') const SizedBox(height: 12),
                      if (appState.selectedServer == 'ZebraSMS') _buildZebraRangeField(appState),
                      if (appState.selectedServer == 'MKNetwork') _buildMkRangeField(appState),
                      if (appState.selectedServer == 'StexSMS') _buildStexRangeField(appState),
                      const SizedBox(height: 16),
                      _buildStandaloneRangeInput(appState),
                      const SizedBox(height: 20),
                      _buildActiveNumbersList(appState),
                    ] 
                    else ...[
                      _buildBackendPanel(appState),
                      const SizedBox(height: 20),
                      _buildActiveNumbersList(appState),
                    ],
                    
                    const SizedBox(height: 24),
                    _buildLiveLogs(appState),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, AppState appState) {
    return Row(
      children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFA855F7), Color(0xFF6D28D9)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: const Center(child: Text("V", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -1))),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Hi, ${appState.username}", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const Text("Vynora SMS Collection Hub", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 10)),
            ],
          ),
        ),
        
        GestureDetector(
          onTap: () => _showNotifications(appState),
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFF3B82F6).withOpacity(0.15), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.3))),
            child: Stack(
              children: [
                const Icon(Icons.notifications_rounded, color: Color(0xFF60A5FA), size: 20),
                if (appState.notifications.isNotEmpty)
                  Positioned(
                    right: 0, top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                      child: Text("${appState.notifications.length}", style: const TextStyle(fontSize: 8, color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
              ],
            ),
          ),
        ),

        if (appState.isAdmin)
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminScreen())),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.red.withOpacity(0.15), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.red.withOpacity(0.3))),
              child: const Icon(Icons.admin_panel_settings_rounded, color: Colors.redAccent, size: 20),
            ),
          ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.1))),
            child: const Icon(Icons.settings_outlined, color: Colors.white, size: 20),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // UI NOTIFIKASI BARU (SUPER ELEGAN)
  // ==========================================
  void _showNotifications(AppState appState) {
    appState.fetchNotifications(); 
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.6, // Ketinggian pas
        decoration: const BoxDecoration(
          color: Color(0xFF130A26), 
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 20, spreadRadius: 5)],
        ),
        child: Column(
          children: [
            // Drag Handle
            Container(margin: const EdgeInsets.only(top: 12), width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: const Color(0xFF3B82F6).withOpacity(0.15), shape: BoxShape.circle),
                        child: const Icon(Icons.campaign_rounded, color: Color(0xFF60A5FA), size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Text("Notifications", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  if (appState.notifications.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        appState.clearNotifications();
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: const Text("Clear All", style: TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    )
                ],
              ),
            ),
            
            const Divider(color: Colors.white12, height: 1),
            
            // Content
            Expanded(
              child: appState.notifications.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.notifications_off_outlined, size: 60, color: Colors.white.withOpacity(0.1)),
                        const SizedBox(height: 16),
                        const Text("No notifications yet", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 14)),
                        const SizedBox(height: 4),
                        const Text("You're all caught up!", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 11)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: appState.notifications.length,
                    itemBuilder: (context, index) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.03),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withOpacity(0.05)),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [VynoraTheme.primary.withOpacity(0.5), VynoraTheme.primaryDark.withOpacity(0.5)]),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.message_rounded, color: Colors.white, size: 18),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("Admin Broadcast", style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  Text(appState.notifications[index], style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServerSelector(AppState appState) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withOpacity(0.08))),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            _buildPill("Zebra", Icons.cloud_outlined, appState.selectedServer == 'ZebraSMS', () => appState.switchServer('ZebraSMS')),
            const SizedBox(width: 4),
            _buildPill("MK", Icons.dns_outlined, appState.selectedServer == 'MKNetwork', () => appState.switchServer('MKNetwork')),
            const SizedBox(width: 4),
            _buildPill("Stex", Icons.security, appState.selectedServer == 'StexSMS', () => appState.switchServer('StexSMS')),
            const SizedBox(width: 4),
            _buildPill("Lamix", Icons.terminal, appState.selectedServer == 'Lamix', () => appState.switchServer('Lamix')),
            const SizedBox(width: 4),
            _buildPill("Nexor", Icons.api, appState.selectedServer == 'Nexor', () => appState.switchServer('Nexor')),
          ],
        ),
      ),
    );
  }

  Widget _buildPill(String label, IconData icon, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          gradient: isActive ? VynoraTheme.primaryGradient : null,
          color: isActive ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: isActive ? Colors.white : VynoraTheme.textSecondary),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: isActive ? Colors.white : VynoraTheme.textSecondary, fontSize: 12, fontWeight: isActive ? FontWeight.w800 : FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildZebraSenderField(AppState appState) => _buildPickerField(
        label: "SENDER ID",
        hintText: appState.platforms.isEmpty ? "Loading..." : "Tap to select",
        currentDisplay: appState.selectedPlatform.isNotEmpty ? appState.selectedPlatform : "Not selected",
        onTap: appState.platforms.isEmpty ? null : () async {
          final picked = await _showPicker(
            title: "Select Sender ID",
            items: appState.platforms,
            titleBuilder: (i) => i['sender']?.toString() ?? 'Unknown',
            subtitleBuilder: (i) { final r = i['ranges']; return (r is List && r.isNotEmpty) ? '${r.length} ranges' : 'No ranges'; },
            valueOf: (i) => i['sender']?.toString() ?? '',
            currentValue: appState.selectedPlatform,
          );
          if (picked != null && picked.isNotEmpty) appState.setZebraPlatform(picked);
        },
      );

  Widget _buildZebraRangeField(AppState appState) {
    final sp = appState.platforms.firstWhere((p) => p['sender']?.toString() == appState.selectedPlatform, orElse: () => <String, dynamic>{});
    final ranges = (sp['ranges'] is List) ? List<dynamic>.from(sp['ranges']) : <dynamic>[];
    return _buildPickerField(
      label: "RANGE",
      hintText: ranges.isEmpty ? "Select sender first" : "Tap to select range",
      currentDisplay: appState.selectedRange.isNotEmpty ? appState.selectedRange : "Not selected",
      onTap: ranges.isEmpty ? null : () async {
        final picked = await _showPicker(
          title: "Select Range",
          items: ranges.map((r) => {'range': r.toString()}).toList(),
          titleBuilder: (i) => i['range']?.toString() ?? 'Unknown',
          valueOf: (i) => i['range']?.toString() ?? '',
          currentValue: appState.selectedRange,
        );
        if (picked != null && picked.isNotEmpty) appState.setZebraRange(picked);
      },
    );
  }

  Widget _buildMkRangeField(AppState appState) {
    if (appState.isMkLoading) return _buildLoadingState();
    if (appState.mkError.isNotEmpty) return _buildErrorState(appState.mkError);
    if (appState.mkRanges.isEmpty) return _buildEmptyState("No ranges available");

    return _buildPickerField(
      label: "RANGE",
      hintText: "Tap to select",
      currentDisplay: appState.selectedMkRange.isNotEmpty ? appState.selectedMkRange : "Not selected",
      onTap: () async {
        final picked = await _showPicker(
          title: "Select Range (${appState.mkRanges.length})",
          items: appState.mkRanges,
          titleBuilder: (i) => i['country']?.toString() ?? i['range']?.toString() ?? 'Unknown',
          subtitleBuilder: (i) {
            final op = i['operator']?.toString() ?? '';
            final p = i['supported_platforms'];
            String ps = '';
            if (i['all_platforms'] == true) { ps = 'All'; } else if (p is List && p.isNotEmpty) { ps = p.join(', '); }
            return [op, ps].where((s) => s.isNotEmpty).join(' • ');
          },
          trailingBuilder: (i) => (i['health']?.toString() ?? '').toUpperCase(),
          dotColorBuilder: (i) {
            final h = i['health']?.toString() ?? 'idle';
            return h == 'excellent' ? const Color(0xFF10B981) : h == 'good' ? const Color(0xFF3B82F6) : VynoraTheme.textMuted;
          },
          valueOf: (i) => i['range']?.toString() ?? '',
          currentValue: appState.selectedMkRange,
        );
        if (picked != null && picked.isNotEmpty) appState.setMkRange(picked);
      },
    );
  }

  Widget _buildStexRangeField(AppState appState) {
    if (appState.isStexLoading) return _buildLoadingState();
    if (appState.stexError.isNotEmpty) return _buildErrorState(appState.stexError);
    if (appState.stexRanges.isEmpty) return _buildEmptyState("No ranges available");

    return _buildPickerField(
      label: "SENDER / RANGE",
      hintText: "Tap to select",
      currentDisplay: appState.selectedStexRange.isNotEmpty ? "${appState.selectedStexPlatform} - ${appState.selectedStexRange}" : "Not selected",
      onTap: () async {
        final picked = await _showPicker(
          title: "Select Stex Range (${appState.stexRanges.length})",
          items: appState.stexRanges,
          titleBuilder: (i) => i['sid']?.toString() ?? 'Unknown',
          subtitleBuilder: (i) => i['range']?.toString() ?? '',
          valueOf: (i) => i['range']?.toString() ?? '',
          currentValue: appState.selectedStexRange,
        );
        if (picked != null && picked.isNotEmpty) {
          final item = appState.stexRanges.firstWhere((e) => e['range'] == picked);
          appState.setStexPlatform(item['sid'], picked);
        }
      },
    );
  }

  Widget _buildPickerField({required String label, required String hintText, required String currentDisplay, required VoidCallback? onTap}) {
    final hasValue = currentDisplay != 'Not selected' && currentDisplay != 'Loading...';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withOpacity(0.06))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          const SizedBox(height: 6),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(color: onTap == null ? Colors.black26 : Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white.withOpacity(0.08))),
              child: Row(
                children: [
                  Expanded(child: Text(hasValue ? currentDisplay : hintText, style: TextStyle(color: hasValue ? Colors.white : VynoraTheme.textMuted, fontSize: 13, fontFamily: 'monospace', fontWeight: hasValue ? FontWeight.bold : FontWeight.normal), overflow: TextOverflow.ellipsis)),
                  if (onTap != null) const Icon(Icons.keyboard_arrow_down, color: VynoraTheme.primaryLight, size: 18) else const Icon(Icons.lock_outline, color: VynoraTheme.textMuted, size: 14),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStandaloneRangeInput(AppState appState) {
    final isCurrentLoading = appState.loadingServer == appState.selectedServer;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.06))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("CUSTOM RANGE (OPTIONAL)", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          const SizedBox(height: 8),
          TextField(
            controller: _rangeController,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontFamily: 'monospace'),
            decoration: InputDecoration(
              hintText: appState.selectedServer == 'ZebraSMS' ? appState.selectedRange : appState.selectedServer == 'MKNetwork' ? appState.selectedMkRange : appState.selectedStexRange,
              hintStyle: const TextStyle(color: VynoraTheme.textMuted, fontSize: 12),
              prefixIcon: const Icon(Icons.tag, color: VynoraTheme.textSecondary, size: 18),
              filled: true, fillColor: Colors.black26,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity, height: 48,
            child: ElevatedButton(
              onPressed: isCurrentLoading ? null : () async {
                final err = await appState.requestNumber(_rangeController.text.trim());
                if (err != null && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: Colors.redAccent));
                }
              },
              style: ElevatedButton.styleFrom(padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), backgroundColor: Colors.transparent, shadowColor: Colors.transparent),
              child: Ink(
                decoration: BoxDecoration(gradient: isCurrentLoading ? null : VynoraTheme.primaryGradient, color: isCurrentLoading ? Colors.white10 : null, borderRadius: BorderRadius.circular(12), boxShadow: isCurrentLoading ? null : [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))]),
                child: Center(
                  child: isCurrentLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.bolt, color: Colors.white, size: 20), SizedBox(width: 6), Text("GET NUMBER", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1))]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackendPanel(AppState appState) {
    final isCurrentLoading = appState.loadingServer == appState.selectedServer;
    final isLamix = appState.selectedServer == 'Lamix';
    final color = isLamix ? const Color(0xFF00BCD4) : const Color(0xFFF59E0B);
    final icon = isLamix ? Icons.terminal : Icons.api;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color.withOpacity(0.12), Colors.white.withOpacity(0.02)]),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(gradient: LinearGradient(colors: [color, color.withOpacity(0.7)]), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: Colors.white, size: 18)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("${appState.selectedServer} Server", style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    const Text("Automatic random pool from backend", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 10)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity, height: 48,
            child: ElevatedButton(
              onPressed: isCurrentLoading ? null : () async {
                final err = await appState.requestNumber('');
                if (err != null && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: Colors.redAccent));
                }
              },
              style: ElevatedButton.styleFrom(padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), backgroundColor: Colors.transparent, shadowColor: Colors.transparent),
              child: Ink(
                decoration: BoxDecoration(
                  gradient: isCurrentLoading ? null : LinearGradient(colors: [color, color.withOpacity(0.7)]),
                  color: isCurrentLoading ? Colors.white10 : null,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: isCurrentLoading
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.bolt, color: Colors.white, size: 20), SizedBox(width: 8), Text("GET NUMBER", style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 1))]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveNumbersList(AppState appState) {
    final filtered = appState.activeNumbers.where((n) => n.server == appState.selectedServer).toList();
    if (filtered.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("ACTIVE NUMBERS (${filtered.length})", style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            GestureDetector(onTap: () => appState.clearActiveNumbers(), child: const Text("Clear All", style: TextStyle(color: Colors.redAccent, fontSize: 9, fontWeight: FontWeight.bold))),
          ],
        ),
        const SizedBox(height: 10),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filtered.length,
          itemBuilder: (context, index) => _buildNumberCard(appState, filtered[index]),
        ),
      ],
    );
  }

  Widget _buildNumberCard(AppState appState, ActiveNumber n) {
    final hasOtp = n.otp.isNotEmpty;
    final isPending = n.status == 'pending' && !n.isExpired;
    final isExpired = n.status == 'expired' || n.isExpired;
    final isBackend = ['Lamix', 'Nexor'].contains(n.server);

    Color statusColor;
    String statusLabel;
    
    if (hasOtp) {
      if (isExpired) { statusLabel = "EXPIRED"; statusColor = const Color(0xFFF59E0B); } 
      else { statusLabel = "SUCCESS"; statusColor = const Color(0xFF10B981); }
    } else if (isPending) { statusLabel = "WAITING"; statusColor = const Color(0xFF3B82F6); } 
    else { statusLabel = "EXPIRED"; statusColor = Colors.redAccent; }

    String timerText = "--:--";
    if (isPending && !isBackend) {
      final left = n.timeLeft.inSeconds;
      final m = (left ~/ 60).toString().padLeft(2, '0');
      final s = (left % 60).toString().padLeft(2, '0');
      timerText = "$m:$s";
    }

    Color borderColor = hasOtp ? (isExpired ? const Color(0xFFF59E0B).withOpacity(0.4) : const Color(0xFF10B981).withOpacity(0.4)) : Colors.white.withOpacity(0.08);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: hasOtp ? [(isExpired ? const Color(0xFFF59E0B) : const Color(0xFF10B981)).withOpacity(0.08), Colors.white.withOpacity(0.02)] : [Colors.white.withOpacity(0.03), Colors.white.withOpacity(0.01)]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: hasOtp && !isExpired ? [BoxShadow(color: const Color(0xFF10B981).withOpacity(0.1), blurRadius: 15)] : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: statusColor.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                  child: Row(children: [_buildPulseDot(statusColor, isPending), const SizedBox(width: 6), Text(statusLabel, style: TextStyle(color: statusColor, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1))]),
                ),
                Row(
                  children: [
                    if (isPending && !isBackend) ...[
                      const Icon(Icons.timer_outlined, color: Color(0xFF3B82F6), size: 12),
                      const SizedBox(width: 4),
                      Text(timerText, style: const TextStyle(color: Color(0xFF3B82F6), fontSize: 11, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                      const SizedBox(width: 10),
                    ],
                    GestureDetector(onTap: () => appState.deleteActiveNumber(n.id), child: const Icon(Icons.close, color: VynoraTheme.textMuted, size: 16)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text("YOUR NUMBER", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 4),
            Row(children: [Expanded(child: Text(n.number, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, fontFamily: 'monospace'), overflow: TextOverflow.ellipsis)), _buildCopyChip(n.number)]),
            const SizedBox(height: 12),
            const Text("VERIFICATION CODE", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 4),
            if (hasOtp)
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(color: (isExpired ? const Color(0xFFF59E0B) : const Color(0xFF10B981)).withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: (isExpired ? const Color(0xFFF59E0B) : const Color(0xFF10B981)).withOpacity(0.3))),
                      child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(n.otp, style: TextStyle(color: (isExpired ? const Color(0xFFF59E0B) : const Color(0xFF10B981)), fontSize: 20, fontWeight: FontWeight.w900, fontFamily: 'monospace', letterSpacing: 4))),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildCopyChip(n.otp, isOtp: true),
                ],
              )
            else if (isPending)
              const Padding(padding: EdgeInsets.symmetric(vertical: 2), child: Text("Waiting for SMS...", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 13, fontStyle: FontStyle.italic)))
            else
              const Padding(padding: EdgeInsets.symmetric(vertical: 2), child: Text("No OTP received", style: TextStyle(color: Colors.redAccent, fontSize: 13, fontStyle: FontStyle.italic))),

            if (hasOtp && n.fullSms.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(6), border: Border.all(color: Colors.white.withOpacity(0.05))), child: Text(n.fullSms, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, height: 1.4), maxLines: 2, overflow: TextOverflow.ellipsis)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLiveLogs(AppState appState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(children: [
              const Text("LIVE LOGS", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              const SizedBox(width: 8),
              if (appState.liveLogs.isNotEmpty) Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.15), borderRadius: BorderRadius.circular(6)), child: Text("${appState.liveLogs.length}", style: const TextStyle(color: Color(0xFF10B981), fontSize: 9, fontWeight: FontWeight.bold))),
            ]),
            if (appState.liveLogs.isNotEmpty) GestureDetector(onTap: () => appState.clearLogs(), child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(6)), child: const Text("Clear", style: TextStyle(color: Colors.redAccent, fontSize: 9, fontWeight: FontWeight.bold)))),
          ],
        ),
        const SizedBox(height: 10),
        if (appState.liveLogs.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 30),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.05))),
            child: const Center(child: Column(children: [Icon(Icons.inbox_outlined, color: VynoraTheme.textMuted, size: 30), SizedBox(height: 8), Text("No OTP history yet", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 12))])),
          )
        else
          ListView.builder(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: appState.liveLogs.length,
            itemBuilder: (context, index) {
              final log = appState.liveLogs[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.06))),
                child: Row(
                  children: [
                    Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.15), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 16)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(log.number, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold, fontFamily: 'monospace')), const SizedBox(height: 2), Text("${log.server} • ${log.time}", style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 9))])),
                    Text(log.pureOtp, style: const TextStyle(color: Color(0xFF10B981), fontSize: 16, fontWeight: FontWeight.w900, fontFamily: 'monospace', letterSpacing: 2)),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildLoadingState() => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(16)), child: const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))));
  Widget _buildErrorState(String error) => Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.red.withOpacity(0.3))), child: Text(error, style: const TextStyle(color: Colors.redAccent, fontSize: 10)));
  Widget _buildEmptyState(String msg) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(16)), child: Center(child: Text(msg, style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 12))));

  Widget _buildPulseDot(Color c, bool pulse) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.4, end: 1.0), duration: Duration(milliseconds: pulse ? 800 : 1),
        builder: (_, v, __) => Container(width: 6, height: 6, decoration: BoxDecoration(color: c.withOpacity(pulse ? v : 1), shape: BoxShape.circle, boxShadow: [BoxShadow(color: c.withOpacity(0.5 * v), blurRadius: 4, spreadRadius: 1 * v)])),
        onEnd: pulse ? () => setState(() {}) : null,
      );

  Widget _buildCopyChip(String v, {bool isOtp = false}) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () { Clipboard.setData(ClipboardData(text: v)); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("${isOtp ? 'OTP' : 'Number'} copied"), behavior: SnackBarBehavior.floating, backgroundColor: const Color(0xFF10B981), duration: const Duration(seconds: 1))); },
        child: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: (isOtp ? const Color(0xFF10B981) : const Color(0xFF8B5CF6)).withOpacity(0.15), borderRadius: BorderRadius.circular(8), border: Border.all(color: (isOtp ? const Color(0xFF10B981) : const Color(0xFF8B5CF6)).withOpacity(0.3))), child: Icon(Icons.copy_rounded, size: 14, color: isOtp ? const Color(0xFF10B981) : const Color(0xFFA78BFA))),
      );

  Future<String?> _showPicker({required String title, required List<Map<String, dynamic>> items, required String Function(Map<String, dynamic>) titleBuilder, String Function(Map<String, dynamic>)? subtitleBuilder, String Function(Map<String, dynamic>)? trailingBuilder, Color Function(Map<String, dynamic>)? dotColorBuilder, required String Function(Map<String, dynamic>) valueOf, String? currentValue}) {
    return showModalBottomSheet<String>(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (ctx) => _VynoraPickerSheet(title: title, items: items, titleBuilder: titleBuilder, subtitleBuilder: subtitleBuilder, trailingBuilder: trailingBuilder, dotColorBuilder: dotColorBuilder, valueOf: valueOf, currentValue: currentValue));
  }
}

// ============ PICKER SHEET WIDGET ============
class _VynoraPickerSheet extends StatefulWidget {
  final String title; final List<Map<String, dynamic>> items; final String Function(Map<String, dynamic>) titleBuilder;
  final String Function(Map<String, dynamic>)? subtitleBuilder; final String Function(Map<String, dynamic>)? trailingBuilder;
  final Color Function(Map<String, dynamic>)? dotColorBuilder; final String Function(Map<String, dynamic>) valueOf; final String? currentValue;
  const _VynoraPickerSheet({required this.title, required this.items, required this.titleBuilder, this.subtitleBuilder, this.trailingBuilder, this.dotColorBuilder, required this.valueOf, this.currentValue});
  @override State<_VynoraPickerSheet> createState() => _VynoraPickerSheetState();
}

class _VynoraPickerSheetState extends State<_VynoraPickerSheet> {
  final TextEditingController _searchController = TextEditingController(); late List<Map<String, dynamic>> _filtered;
  @override void initState() { super.initState(); _filtered = widget.items; }
  @override void dispose() { _searchController.dispose(); super.dispose(); }
  void _filter(String q) { setState(() { if (q.isEmpty) { _filtered = widget.items; } else { final s = q.toLowerCase(); _filtered = widget.items.where((i) => widget.titleBuilder(i).toLowerCase().contains(s) || (widget.subtitleBuilder?.call(i) ?? '').toLowerCase().contains(s) || widget.valueOf(i).toLowerCase().contains(s)).toList(); } }); }
  @override Widget build(BuildContext context) {
    return Container(height: MediaQuery.of(context).size.height * 0.75, decoration: const BoxDecoration(color: Color(0xFF130A26), borderRadius: BorderRadius.vertical(top: Radius.circular(24))), child: Column(children: [
      Container(margin: const EdgeInsets.only(top: 12), width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
      Padding(padding: const EdgeInsets.fromLTRB(20, 16, 12, 12), child: Row(children: [Expanded(child: Text(widget.title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)), IconButton(icon: const Icon(Icons.close, color: VynoraTheme.textSecondary), onPressed: () => Navigator.pop(context))])),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: TextField(controller: _searchController, onChanged: _filter, style: const TextStyle(color: Colors.white, fontSize: 13), decoration: InputDecoration(hintText: "Search...", hintStyle: const TextStyle(color: VynoraTheme.textMuted), prefixIcon: const Icon(Icons.search, color: VynoraTheme.textSecondary, size: 18), filled: true, fillColor: Colors.white.withOpacity(0.05), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)))),
      const SizedBox(height: 8),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6), child: Text("${_filtered.length} item${_filtered.length > 1 ? 's' : ''}", style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10))),
      const Divider(color: Colors.white12, height: 1),
      Expanded(child: _filtered.isEmpty ? const Center(child: Text("No results", style: TextStyle(color: VynoraTheme.textMuted))) : ListView.builder(padding: const EdgeInsets.symmetric(vertical: 8), itemCount: _filtered.length, itemBuilder: (ctx, i) {
        final item = _filtered[i]; final value = widget.valueOf(item); final isSelected = widget.currentValue == value; final dc = widget.dotColorBuilder?.call(item); final sub = widget.subtitleBuilder?.call(item); final tr = widget.trailingBuilder?.call(item);
        return InkWell(onTap: () => Navigator.pop(context, value), child: Container(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12), decoration: BoxDecoration(color: isSelected ? const Color(0xFF8B5CF6).withOpacity(0.1) : null, border: Border(bottom: BorderSide(color: Colors.white12, width: 0.5))), child: Row(children: [
          if (dc != null) ...[Container(width: 6, height: 6, decoration: BoxDecoration(color: dc, shape: BoxShape.circle)), const SizedBox(width: 10)],
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.titleBuilder(item), style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500), overflow: TextOverflow.ellipsis), if (sub != null && sub.isNotEmpty) Text(sub, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, fontFamily: 'monospace'), overflow: TextOverflow.ellipsis)])),
          if (tr != null && tr.isNotEmpty) Padding(padding: const EdgeInsets.only(left: 6), child: Text(tr, style: TextStyle(color: dc ?? VynoraTheme.textMuted, fontSize: 9, fontWeight: FontWeight.bold))),
          if (isSelected) ...[const SizedBox(width: 6), const Icon(Icons.check_circle, color: Color(0xFFA78BFA), size: 16)],
        ])));
      })),
    ]));
  }
}
