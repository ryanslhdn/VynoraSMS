import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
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
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final hp = MediaQuery.of(context).size.width < 360 ? 12.0 : 20.0;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF130A26), Color(0xFF0A0518), Color(0xFF05020D)])),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: hp, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context, appState),
                if (appState.notifications.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _buildNotificationBanner(appState),
                ],
                const SizedBox(height: 20),
                _buildServerSelector(appState),
                const SizedBox(height: 20),
                
                if (['ZebraSMS', 'MKNetwork', 'StexSMS'].contains(appState.selectedStandaloneServer)) ...[
                  _buildStandaloneUI(appState),
                ] else ...[
                  _buildBackendUI(appState),
                ],
                
                const SizedBox(height: 24),
                _buildLiveLogs(appState),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, AppState appState) {
    return Row(
      children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFA855F7), Color(0xFF6D28D9)]), borderRadius: BorderRadius.circular(14)), child: const Center(child: Text("V", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("Hi, ${appState.username}", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)), const Text("Vynora SMS Collection Hub", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 10))])),
        if (appState.isAdmin) GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminScreen())), child: Container(margin: const EdgeInsets.only(right: 8), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.red.withOpacity(0.2), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.admin_panel_settings, color: Colors.redAccent, size: 20))),
        GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())), child: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.settings_outlined, color: Colors.white, size: 20))),
      ],
    );
  }

  Widget _buildNotificationBanner(AppState appState) {
    return Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFF3B82F6).withOpacity(0.15), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF3B82F6).withOpacity(0.3))), child: Row(children: [const Icon(Icons.campaign, color: Color(0xFF60A5FA), size: 20), const SizedBox(width: 10), Expanded(child: Text(appState.notifications.first, style: const TextStyle(color: Colors.white, fontSize: 12)))]));
  }

  Widget _buildServerSelector(AppState appState) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(14)),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildPill("Zebra", Icons.cloud_outlined, appState.selectedStandaloneServer == 'ZebraSMS', () => appState.switchServer('ZebraSMS')),
            _buildPill("MK", Icons.dns_outlined, appState.selectedStandaloneServer == 'MKNetwork', () => appState.switchServer('MKNetwork')),
            _buildPill("Stex", Icons.security, appState.selectedStandaloneServer == 'StexSMS', () => appState.switchServer('StexSMS')),
            _buildPill("Lamix", Icons.terminal, appState.selectedBackendServer == 'Lamix', () => appState.switchServer('Lamix')),
            _buildPill("Nexor", Icons.api, appState.selectedBackendServer == 'Nexor', () => appState.switchServer('Nexor')),
          ],
        ),
      ),
    );
  }

  Widget _buildPill(String label, IconData icon, bool isActive, VoidCallback onTap) {
    return GestureDetector(onTap: onTap, child: AnimatedContainer(duration: const Duration(milliseconds: 250), margin: const EdgeInsets.only(right: 4), padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12), decoration: BoxDecoration(gradient: isActive ? VynoraTheme.primaryGradient : null, borderRadius: BorderRadius.circular(10)), child: Row(children: [Icon(icon, size: 14, color: isActive ? Colors.white : VynoraTheme.textSecondary), const SizedBox(width: 6), Text(label, style: TextStyle(color: isActive ? Colors.white : VynoraTheme.textSecondary, fontSize: 12, fontWeight: isActive ? FontWeight.bold : FontWeight.normal))])));
  }

  Widget _buildStandaloneUI(AppState appState) {
    return Column(
      children: [
        _buildDropdownUI(appState),
        const SizedBox(height: 16),
        TextField(controller: _rangeController, style: const TextStyle(color: Colors.white), decoration: InputDecoration(hintText: "Custom Range (Optional)", hintStyle: const TextStyle(color: VynoraTheme.textMuted), filled: true, fillColor: Colors.white.withOpacity(0.05), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, height: 50, child: ElevatedButton(onPressed: appState.isLoading ? null : () => appState.getNumber(_rangeController.text), style: ElevatedButton.styleFrom(backgroundColor: VynoraTheme.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: appState.isLoading ? const CircularProgressIndicator() : const Text("GET NUMBER"))),
        const SizedBox(height: 20),
        ...appState.standaloneActiveNumbers.map((n) => _buildNumberCard(appState, n, true)).toList(),
      ],
    );
  }

  Widget _buildDropdownUI(AppState appState) {
    if (appState.selectedStandaloneServer == 'ZebraSMS' && appState.platforms.isNotEmpty) {
      return Row(children: [
        Expanded(child: _buildDropdown("Platform", appState.selectedPlatform, appState.platforms.map((e) => e['sender'].toString()).toList(), (val) => appState.setZebraPlatform(val!))),
        const SizedBox(width: 8),
        Expanded(child: _buildDropdown("Range", appState.selectedRange, (appState.platforms.firstWhere((e) => e['sender'] == appState.selectedPlatform, orElse: () => {'ranges': []})['ranges'] as List).map((e) => e.toString()).toList(), (val) => appState.setZebraRange(val!))),
      ]);
    } else if (appState.selectedStandaloneServer == 'MKNetwork' && appState.mkRanges.isNotEmpty) {
      return _buildDropdown("Range", appState.selectedMkRange, appState.mkRanges.map((e) => e['range'].toString()).toList(), (val) => appState.setMkRange(val!));
    } else if (appState.selectedStandaloneServer == 'StexSMS' && appState.stexRanges.isNotEmpty) {
      return _buildDropdown("Range", appState.selectedStexRange, appState.stexRanges.map((e) => e['range'].toString()).toList(), (val) => appState.setStexPlatform(appState.stexRanges.firstWhere((e) => e['range'] == val)['sid'], val!));
    }
    return const SizedBox();
  }

  Widget _buildDropdown(String label, String value, List<String> items, ValueChanged<String?> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white12)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value.isEmpty ? null : value,
          isExpanded: true,
          hint: Text(label, style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 12)),
          dropdownColor: const Color(0xFF130A26),
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(color: Colors.white, fontSize: 12)))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildBackendUI(AppState appState) {
    return Column(
      children: [
        SizedBox(width: double.infinity, height: 50, child: ElevatedButton(onPressed: appState.isLoading ? null : () => appState.getNumber(''), style: ElevatedButton.styleFrom(backgroundColor: VynoraTheme.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: appState.isLoading ? const CircularProgressIndicator() : const Text("GET NUMBER (AUTO POOL)"))),
        const SizedBox(height: 20),
        ...appState.backendActiveNumbers.map((n) => _buildNumberCard(appState, n, false)).toList(),
      ],
    );
  }

  Widget _buildNumberCard(AppState appState, Map<String, dynamic> n, bool isStandalone) {
    final hasOtp = n['otp'] != null && n['otp'].toString().isNotEmpty;
    final status = n['status'] ?? 'pending';
    final statusColor = hasOtp ? const Color(0xFF10B981) : status == 'pending' ? const Color(0xFF3B82F6) : Colors.redAccent;
    final statusLabel = hasOtp ? "SUCCESS" : status == 'pending' ? "WAITING" : "EXPIRED";

    return Container(
      margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(16), border: Border.all(color: hasOtp ? const Color(0xFF10B981).withOpacity(0.4) : Colors.white12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: statusColor.withOpacity(0.15), borderRadius: BorderRadius.circular(6)), child: Text(statusLabel, style: TextStyle(color: statusColor, fontSize: 9, fontWeight: FontWeight.bold))),
              IconButton(icon: const Icon(Icons.close, size: 16, color: Colors.grey), onPressed: () => appState.deleteActiveNumber(n['number'].toString(), isStandalone)),
            ],
          ),
          const SizedBox(height: 8),
          Text(n['number'].toString(), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
          if (hasOtp) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3))),
              child: Text(n['otp'].toString(), style: const TextStyle(color: Color(0xFF10B981), fontSize: 20, fontWeight: FontWeight.w900, fontFamily: 'monospace')),
            ),
          ] else if (status == 'pending') ...[
            const SizedBox(height: 10),
            const Text("Waiting for SMS...", style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)),
          ],
        ],
      ),
    );
  }

  Widget _buildLiveLogs(AppState appState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("LIVE LOGS", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (appState.liveLogs.isEmpty) const Text("No logs yet", style: TextStyle(color: VynoraTheme.textMuted)),
        ...appState.liveLogs.map((log) => ListTile(title: Text(log.number, style: const TextStyle(color: Colors.white)), subtitle: Text("${log.server} • ${log.time}", style: const TextStyle(color: VynoraTheme.textSecondary)), trailing: Text(log.pureOtp, style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold)))).toList(),
      ],
    );
  }
}
