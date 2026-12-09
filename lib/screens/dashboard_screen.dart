import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../models/lamix_number.dart';
import '../utils/theme.dart';
import 'settings_screen.dart';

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
    final screenWidth = MediaQuery.of(context).size.width;
    final hp = screenWidth < 360 ? 12.0 : (screenWidth < 600 ? 20.0 : 28.0);
    final maxWidth = screenWidth >= 600 ? 560.0 : double.infinity;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A0F2E), Color(0xFF0F0920), VynoraTheme.bgDark],
            stops: [0.0, 0.4, 1.0],
          ),
        ),
        child: SafeArea(
          child: RefreshIndicator(
            color: VynoraTheme.primary,
            backgroundColor: VynoraTheme.bgCard,
            onRefresh: () async {
              if (appState.selectedServer == 'LamixSMS') {
                await appState.importLamixNumbers();
              } else {
                await appState.fetchPlatforms();
              }
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: hp, vertical: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(context),
                      const SizedBox(height: 24),
                      _buildServerSelector(appState),
                      const SizedBox(height: 20),
                      if (appState.selectedServer == 'ZebraSMS') ...[
                        _buildZebraSenderField(appState),
                        const SizedBox(height: 12),
                        _buildZebraRangeField(appState),
                        const SizedBox(height: 16),
                        _buildRangeInput(appState),
                      ] else if (appState.selectedServer == 'MKNetwork') ...[
                        _buildMkRangeField(appState),
                        const SizedBox(height: 16),
                        _buildRangeInput(appState),
                      ] else ...[
                        _buildLamixPanel(appState),
                      ],
                      const SizedBox(height: 20),
                      _buildActiveSession(appState),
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
      ),
    );
  }

  // ============ HEADER ============
  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(
            gradient: VynoraTheme.primaryGradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: VynoraTheme.primary.withOpacity(0.5), blurRadius: 24, offset: const Offset(0, 6))],
          ),
          child: const Center(child: Text("V", style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold))),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Vynora SMS", style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: -0.5)),
              SizedBox(height: 2),
              Text("SMS Panel Collection Hub", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 11)),
            ],
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: VynoraTheme.border, width: 1)),
            child: const Icon(Icons.settings_outlined, color: VynoraTheme.textPrimary, size: 22),
          ),
        ),
      ],
    );
  }

  // ============ SERVER SELECTOR ============
  Widget _buildServerSelector(AppState appState) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: VynoraTheme.border, width: 1)),
      child: Row(
        children: [
          Expanded(child: _buildPill("Zebra", Icons.cloud_outlined, appState.selectedServer == 'ZebraSMS', () {
            if (appState.selectedServer != 'ZebraSMS') appState.updateSettings('ZebraSMS', appState.useCustomApi, appState.customApiKey);
          })),
          const SizedBox(width: 4),
          Expanded(child: _buildPill("MK", Icons.dns_outlined, appState.selectedServer == 'MKNetwork', () {
            if (appState.selectedServer != 'MKNetwork') appState.updateSettings('MKNetwork', appState.useCustomApi, appState.customApiKey);
          })),
          const SizedBox(width: 4),
          Expanded(child: _buildPill("Lamix", Icons.terminal, appState.selectedServer == 'LamixSMS', () {
            if (appState.selectedServer != 'LamixSMS') appState.updateSettings('LamixSMS', appState.useCustomApi, appState.customApiKey);
          })),
        ],
      ),
    );
  }

  Widget _buildPill(String label, IconData icon, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          gradient: isActive ? VynoraTheme.primaryGradient : null,
          color: isActive ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: isActive ? [BoxShadow(color: VynoraTheme.primary.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))] : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: isActive ? Colors.white : VynoraTheme.textSecondary),
            const SizedBox(width: 4),
            Flexible(child: Text(label, style: TextStyle(color: isActive ? Colors.white : VynoraTheme.textSecondary, fontSize: 12, fontWeight: isActive ? FontWeight.bold : FontWeight.w500), overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }

  // ============ LAMIX PANEL ============
  Widget _buildLamixPanel(AppState appState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: VynoraTheme.bgCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF00BCD4).withOpacity(0.3), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF00BCD4), Color(0xFF0097A7)]), borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.terminal, color: Colors.white, size: 16),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Lamix Number Pool", style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
                        SizedBox(height: 2),
                        Text("Random pick from your pool", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 10)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFF00BCD4).withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                    child: Text("${appState.lamixPool.length}", style: const TextStyle(color: Color(0xFF4DD0E1), fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              if (appState.lamixToken.isEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: VynoraTheme.warning.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: VynoraTheme.warning.withOpacity(0.3), width: 1)),
                  child: const Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: VynoraTheme.warning, size: 16),
                      SizedBox(width: 8),
                      Expanded(child: Text("Set Lamix API Token in Settings first", style: TextStyle(color: VynoraTheme.warning, fontSize: 11, fontWeight: FontWeight.w500))),
                    ],
                  ),
                ),
              ],
              if (appState.lamixImportError.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: VynoraTheme.error.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: VynoraTheme.error.withOpacity(0.3), width: 1)),
                  child: Text(appState.lamixImportError, style: const TextStyle(color: VynoraTheme.error, fontSize: 10)),
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: (appState.isLamixImporting || appState.lamixToken.isEmpty)
                      ? null
                      : () => _handleLamixGetNumber(appState),
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                  ),
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: (appState.isLamixImporting || appState.lamixToken.isEmpty)
                          ? null
                          : const LinearGradient(colors: [Color(0xFF00BCD4), Color(0xFF0097A7)]),
                      color: (appState.isLamixImporting || appState.lamixToken.isEmpty) ? VynoraTheme.bgElevated : null,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: (appState.isLamixImporting || appState.lamixToken.isEmpty)
                          ? null
                          : [BoxShadow(color: const Color(0xFF00BCD4).withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))],
                    ),
                    child: Center(
                      child: appState.isLamixImporting
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                                const SizedBox(width: 10),
                                Text(
                                  "Loading ${appState.lamixImportProgress > 0 ? appState.lamixImportProgress : ''}...",
                                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                                ),
                              ],
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  appState.lamixPool.isEmpty ? Icons.cloud_download : Icons.bolt,
                                  color: appState.lamixToken.isEmpty ? VynoraTheme.textMuted : Colors.white,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  appState.lamixPool.isEmpty ? "LOAD POOL" : "GET NUMBER",
                                  style: TextStyle(
                                    color: appState.lamixToken.isEmpty ? VynoraTheme.textMuted : Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
              if (appState.lamixPool.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Center(
                  child: Text(
                    "Tap again for different numbers",
                    style: TextStyle(color: VynoraTheme.textMuted, fontSize: 9, fontStyle: FontStyle.italic),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (appState.lamixPool.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: VynoraTheme.border, width: 1)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("FILTER", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                    if (appState.lamixFilterCountry.isNotEmpty || appState.lamixFilterService.isNotEmpty)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => appState.clearLamixFilters(),
                        child: const Text("Clear", style: TextStyle(color: VynoraTheme.error, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _buildFilterDropdown(
                      label: "Country",
                      value: appState.lamixFilterCountry,
                      items: appState.allCountries,
                      onChanged: (v) => appState.setLamixFilterCountry(v ?? ''),
                    )),
                    const SizedBox(width: 8),
                    Expanded(child: _buildFilterDropdown(
                      label: "Service",
                      value: appState.lamixFilterService,
                      items: appState.allServices,
                      onChanged: (v) => appState.setLamixFilterService(v ?? ''),
                    )),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _buildLamixNumberList(appState),
        ] else if (!appState.isLamixImporting) ...[
          Container(
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
            decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: VynoraTheme.border, width: 1)),
            child: Column(
              children: [
                Icon(Icons.storage_outlined, color: VynoraTheme.textMuted, size: 48),
                const SizedBox(height: 12),
                const Text("Pool empty", style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text("Tap LOAD POOL to import your Lamix numbers", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 11), textAlign: TextAlign.center),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _handleLamixGetNumber(AppState appState) async {
    if (appState.lamixPool.isEmpty) {
      await appState.importLamixNumbers();
      if (!mounted) return;
      if (appState.lamixPool.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(appState.lamixImportError.isNotEmpty ? appState.lamixImportError : "No numbers in pool after import"),
            behavior: SnackBarBehavior.floating,
            backgroundColor: VynoraTheme.error,
          ),
        );
        return;
      }
    }

    final candidates = appState.getRandomCandidates(3);
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("No candidates match your filters"),
          behavior: SnackBarBehavior.floating,
          backgroundColor: VynoraTheme.warning,
        ),
      );
      return;
    }

    await _showNumberPickerModal(appState, candidates);
  }

  Future<void> _showNumberPickerModal(AppState appState, List<LamixNumber> initialCandidates) async {
    List<LamixNumber> candidates = List.from(initialCandidates);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocalState) {
            return Container(
              decoration: const BoxDecoration(
                color: VynoraTheme.bgCard,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 12),
                      width: 40, height: 4,
                      decoration: BoxDecoration(color: VynoraTheme.border, borderRadius: BorderRadius.circular(2)),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                      child: Row(
                        children: [
                          const Icon(Icons.bolt, color: Color(0xFF4DD0E1), size: 20),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text("Choose a Number", style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 17, fontWeight: FontWeight.bold)),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: VynoraTheme.textSecondary),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        "Pick one of ${candidates.length} random number${candidates.length > 1 ? 's' : ''}",
                        style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 11),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: candidates.map((ln) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: VynoraTheme.bgCardLight,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: VynoraTheme.border, width: 1),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      ln.number,
                                      style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(color: const Color(0xFF00BCD4).withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                                    child: const Text("AVAILABLE", style: TextStyle(color: Color(0xFF4DD0E1), fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Icon(Icons.public, size: 11, color: VynoraTheme.textMuted),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      ln.country,
                                      style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 11),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              if (ln.services.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 4,
                                  runSpacing: 4,
                                  children: ln.services.map((s) => Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(color: VynoraTheme.primary.withOpacity(0.12), borderRadius: BorderRadius.circular(6)),
                                    child: Text(s, style: const TextStyle(color: VynoraTheme.primaryLight, fontSize: 9, fontWeight: FontWeight.w500)),
                                  )).toList(),
                                ),
                              ],
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                height: 36,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF00BCD4),
                                    foregroundColor: Colors.white,
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    appState.monitorLamixNumber(ln);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text("Monitoring ${ln.number}"),
                                        behavior: SnackBarBehavior.floating,
                                        backgroundColor: VynoraTheme.success,
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                  child: const Text("USE THIS NUMBER", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                                ),
                              ),
                            ],
                          ),
                        )).toList(),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: VynoraTheme.primaryLight,
                            side: BorderSide(color: VynoraTheme.primary.withOpacity(0.3), width: 1),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () {
                            final newCandidates = appState.getRandomCandidates(3);
                            if (newCandidates.isEmpty) return;
                            setLocalState(() {
                              candidates = newCandidates;
                            });
                          },
                          icon: const Icon(Icons.shuffle, size: 16),
                          label: const Text("SHUFFLE - 3 DIFFERENT NUMBERS", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFilterDropdown({required String label, required String value, required List<String> items, required ValueChanged<String?> onChanged}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      height: 40,
      decoration: BoxDecoration(color: VynoraTheme.bgCardLight, borderRadius: BorderRadius.circular(10), border: Border.all(color: VynoraTheme.border, width: 1)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value.isEmpty ? null : value,
          isExpanded: true,
          hint: Text(label, style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 12)),
          dropdownColor: VynoraTheme.bgElevated,
          icon: const Icon(Icons.keyboard_arrow_down, color: VynoraTheme.primaryLight, size: 16),
          style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 12),
          items: [
            DropdownMenuItem(value: '', child: Text("All $label", style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 12))),
            ...items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis))),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildLamixNumberList(AppState appState) {
    final filtered = appState.getFilteredPool();
    if (filtered.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: VynoraTheme.border, width: 1)),
        child: const Center(child: Text("No numbers match filters", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 12))),
      );
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: VynoraTheme.border, width: 1)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("${filtered.length} number${filtered.length > 1 ? 's' : ''}", style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 11)),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _showClearPoolDialog(appState),
                  child: const Text("Clear Pool", style: TextStyle(color: VynoraTheme.error, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          ...filtered.take(30).map((n) => _buildNumberTile(appState, n)),
          if (filtered.length > 30)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text("Showing first 30. Refine filters to see more.", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 10)),
            ),
        ],
      ),
    );
  }

  Widget _buildNumberTile(AppState appState, LamixNumber n) {
    final isCurrent = appState.isLamixMonitoring && appState.lamixNumber == n.number;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isCurrent ? VynoraTheme.success.withOpacity(0.08) : VynoraTheme.bgCardLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: isCurrent ? VynoraTheme.success.withOpacity(0.4) : VynoraTheme.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n.number, style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 13, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.public, size: 10, color: VynoraTheme.textMuted),
                        const SizedBox(width: 3),
                        Flexible(child: Text(n.country, style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 10), overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                  ],
                ),
              ),
              if (isCurrent)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(color: VynoraTheme.success.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                  child: const Text("LIVE", style: TextStyle(color: VynoraTheme.success, fontSize: 9, fontWeight: FontWeight.bold)),
                ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _showEditTagsDialog(appState, n),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: VynoraTheme.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                  child: const Icon(Icons.label_outline, size: 14, color: VynoraTheme.primaryLight),
                ),
              ),
              const SizedBox(width: 4),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _confirmDelete(appState, n),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: VynoraTheme.error.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                  child: const Icon(Icons.delete_outline, size: 14, color: VynoraTheme.error),
                ),
              ),
            ],
          ),
          if (n.services.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: n.services.map((s) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: VynoraTheme.primary.withOpacity(0.12), borderRadius: BorderRadius.circular(6)),
                child: Text(s, style: const TextStyle(color: VynoraTheme.primaryLight, fontSize: 9, fontWeight: FontWeight.w500)),
              )).toList(),
            ),
          ],
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 32,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isCurrent ? VynoraTheme.error.withOpacity(0.8) : const Color(0xFF00BCD4),
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                if (isCurrent) {
                  appState.stopLamixMonitoring();
                } else {
                  appState.monitorLamixNumber(n);
                }
              },
              child: Text(
                isCurrent ? "STOP MONITORING" : "USE THIS NUMBER",
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditTagsDialog(AppState appState, LamixNumber n) async {
    final serviceCtrl = TextEditingController(text: n.services.join(', '));
    return showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VynoraTheme.bgCard,
        title: Text("Edit Tags - ${n.number}", style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 14)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Services (comma separated):", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 11)),
            const SizedBox(height: 8),
            TextField(
              controller: serviceCtrl,
              style: const TextStyle(color: VynoraTheme.textPrimary),
              decoration: const InputDecoration(hintText: "e.g. Facebook, WhatsApp"),
            ),
            const SizedBox(height: 12),
            const Text("Auto-tagged from SMS senders will be added automatically when you monitor this number.", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 10, fontStyle: FontStyle.italic)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              final services = serviceCtrl.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
              appState.updateLamixNumberTags(n.number, services);
              Navigator.pop(ctx);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(AppState appState, LamixNumber n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VynoraTheme.bgCard,
        title: const Text("Delete Number?", style: TextStyle(color: VynoraTheme.textPrimary)),
        content: Text("Remove ${n.number} from your local pool?\n\nNote: This does NOT delete the number from Lamix panel, only from this app.", style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 12)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: VynoraTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
    if (ok == true) appState.deleteLamixNumber(n.number);
  }

  Future<void> _showClearPoolDialog(AppState appState) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VynoraTheme.bgCard,
        title: const Text("Clear Entire Pool?", style: TextStyle(color: VynoraTheme.textPrimary)),
        content: const Text("Remove ALL numbers from local pool? This cannot be undone.", style: TextStyle(color: VynoraTheme.textSecondary, fontSize: 12)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: VynoraTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Clear All"),
          ),
        ],
      ),
    );
    if (ok == true) appState.clearLamixPool();
  }

  // ============ ZEBRA FIELDS ============
  Widget _buildZebraSenderField(AppState appState) => _buildPickerField(
        label: "SENDER ID",
        hintText: appState.platforms.isEmpty ? "Loading..." : "Tap to select",
        currentDisplay: appState.selectedPlatform.isNotEmpty ? appState.selectedPlatform : "Not selected",
        onTap: appState.platforms.isEmpty ? null : () async {
          final picked = await _showPicker(
            title: "Select Sender ID",
            items: appState.platforms,
            titleBuilder: (i) => i['sender']?.toString() ?? 'Unknown',
            subtitleBuilder: (i) {
              final r = i['ranges'];
              return (r is List && r.isNotEmpty) ? '${r.length} range${r.length > 1 ? "s" : ""}' : 'No ranges';
            },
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
    if (appState.isMkLoading) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(18), border: Border.all(color: VynoraTheme.border, width: 1)),
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (appState.mkError.isNotEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: VynoraTheme.error.withOpacity(0.08), borderRadius: BorderRadius.circular(18), border: Border.all(color: VynoraTheme.error.withOpacity(0.3), width: 1)),
        child: Text(appState.mkError, style: const TextStyle(color: VynoraTheme.error, fontSize: 10)),
      );
    }
    if (appState.mkRanges.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(18), border: Border.all(color: VynoraTheme.border, width: 1)),
        child: const Center(child: Text("No ranges", style: TextStyle(color: VynoraTheme.textMuted))),
      );
    }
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
            if (i['all_platforms'] == true) {
              ps = 'All';
            } else if (p is List && p.isNotEmpty) {
              ps = p.join(', ');
            }
            return [op, ps].where((s) => s.isNotEmpty).join(' • ');
          },
          trailingBuilder: (i) => (i['health']?.toString() ?? '').toUpperCase(),
          dotColorBuilder: (i) {
            final h = i['health']?.toString() ?? 'idle';
            return h == 'excellent' ? VynoraTheme.success : h == 'good' ? VynoraTheme.info : VynoraTheme.textMuted;
          },
          valueOf: (i) => i['range']?.toString() ?? '',
          currentValue: appState.selectedMkRange,
        );
        if (picked != null && picked.isNotEmpty) appState.setMkRange(picked);
      },
    );
  }

  Widget _buildPickerField({required String label, required String hintText, required String currentDisplay, required VoidCallback? onTap}) {
    final hasValue = currentDisplay != 'Not selected' && currentDisplay != 'Loading...';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(18), border: Border.all(color: VynoraTheme.border, width: 1)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          const SizedBox(height: 10),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: onTap == null ? VynoraTheme.bgDark.withOpacity(0.5) : VynoraTheme.bgCardLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: VynoraTheme.border, width: 1),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      hasValue ? currentDisplay : hintText,
                      style: TextStyle(
                        color: hasValue ? VynoraTheme.textPrimary : VynoraTheme.textMuted,
                        fontSize: 13,
                        fontFamily: 'monospace',
                        fontWeight: hasValue ? FontWeight.bold : FontWeight.normal,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onTap != null) const Icon(Icons.keyboard_arrow_down, color: VynoraTheme.primaryLight) else const Icon(Icons.lock_outline, color: VynoraTheme.textMuted, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRangeInput(AppState appState) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(20), border: Border.all(color: VynoraTheme.border, width: 1)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("CUSTOM RANGE (OPTIONAL)", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          const SizedBox(height: 10),
          TextField(
            controller: _rangeController,
            style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 13, fontFamily: 'monospace'),
            decoration: InputDecoration(
              hintText: appState.selectedServer == 'ZebraSMS' ? appState.selectedRange : appState.selectedMkRange,
              hintStyle: const TextStyle(color: VynoraTheme.textMuted, fontSize: 12),
              prefixIcon: const Icon(Icons.tag, color: VynoraTheme.textSecondary, size: 18),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: appState.isLoading ? null : () => appState.requestNumber(_rangeController.text.trim()),
              style: ElevatedButton.styleFrom(padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), backgroundColor: Colors.transparent, shadowColor: Colors.transparent),
              child: Ink(
                decoration: BoxDecoration(
                  gradient: appState.isLoading ? null : VynoraTheme.primaryGradient,
                  color: appState.isLoading ? VynoraTheme.bgElevated : null,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: appState.isLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.bolt, color: Colors.white, size: 18),
                            SizedBox(width: 6),
                            Text("GET NUMBER", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1)),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveSession(AppState appState) {
    final hasNumber = appState.currentNumber != 'No number yet' && !appState.currentNumber.startsWith('Failed') && !appState.currentNumber.startsWith('Requesting') && !appState.currentNumber.startsWith('Please');
    final hasOtp = appState.currentOtp != 'Waiting for SMS...' && appState.currentOtp.isNotEmpty && appState.currentOtp != 'Waiting...';
    final isWaiting = appState.currentNumber == 'Requesting number...' || (hasNumber && !hasOtp);
    final statusColor = hasOtp ? VynoraTheme.success : isWaiting ? VynoraTheme.warning : VynoraTheme.textMuted;
    final statusLabel = hasOtp ? "SUCCESS" : isWaiting ? "WAITING" : "IDLE";

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [VynoraTheme.bgCardLight, VynoraTheme.bgCard]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hasOtp ? VynoraTheme.success.withOpacity(0.4) : VynoraTheme.border, width: 1.5),
        boxShadow: hasOtp ? [BoxShadow(color: VynoraTheme.success.withOpacity(0.2), blurRadius: 28, spreadRadius: 2)] : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  _buildPulseDot(statusColor, isWaiting || hasOtp),
                  const SizedBox(width: 8),
                  Text(statusLabel, style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                ]),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: VynoraTheme.primary.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                  child: Text(appState.selectedServer, style: const TextStyle(color: VynoraTheme.primaryLight, fontSize: 9, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text("YOUR NUMBER", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(child: Text(appState.currentNumber, style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.bold, fontFamily: 'monospace'), overflow: TextOverflow.ellipsis)),
                if (hasNumber) _buildCopyChip(appState.currentNumber),
              ],
            ),
            const SizedBox(height: 16),
            const Text("VERIFICATION CODE", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    child: Container(
                      key: ValueKey(appState.currentOtp),
                      padding: hasOtp ? const EdgeInsets.symmetric(horizontal: 12, vertical: 6) : EdgeInsets.zero,
                      decoration: hasOtp ? BoxDecoration(color: VynoraTheme.success.withOpacity(0.08), borderRadius: BorderRadius.circular(8), border: Border.all(color: VynoraTheme.success.withOpacity(0.25), width: 1)) : null,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          appState.currentOtp,
                          style: TextStyle(
                            color: hasOtp ? VynoraTheme.success : VynoraTheme.textSecondary,
                            fontSize: hasOtp ? 22 : 14,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                            letterSpacing: hasOtp ? 4 : 0.5,
                            fontStyle: hasOtp ? FontStyle.normal : FontStyle.italic,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (hasOtp) _buildCopyChip(appState.currentOtp, isOtp: true),
              ],
            ),
            if (appState.currentFullSms.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: VynoraTheme.bgDark.withOpacity(0.5), borderRadius: BorderRadius.circular(8), border: Border.all(color: VynoraTheme.border, width: 1)),
                child: Text(appState.currentFullSms, style: const TextStyle(color: VynoraTheme.textSecondary, fontSize: 10, height: 1.5)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPulseDot(Color c, bool pulse) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.4, end: 1.0),
        duration: Duration(milliseconds: pulse ? 800 : 1),
        builder: (_, v, __) => Container(
          width: 8, height: 8,
          decoration: BoxDecoration(color: c.withOpacity(pulse ? v : 1), shape: BoxShape.circle, boxShadow: [BoxShadow(color: c.withOpacity(0.5 * v), blurRadius: 6, spreadRadius: 1.5 * v)]),
        ),
        onEnd: pulse ? () => setState(() {}) : null,
      );

  Widget _buildCopyChip(String v, {bool isOtp = false}) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Clipboard.setData(ClipboardData(text: v));
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text("${isOtp ? 'OTP' : 'Number'} copied"),
            behavior: SnackBarBehavior.floating,
            backgroundColor: VynoraTheme.success,
            duration: const Duration(seconds: 1),
          ));
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: (isOtp ? VynoraTheme.success : VynoraTheme.primary).withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: (isOtp ? VynoraTheme.success : VynoraTheme.primary).withOpacity(0.3), width: 1),
          ),
          child: Row(children: [
            Icon(Icons.copy_rounded, size: 12, color: isOtp ? VynoraTheme.success : VynoraTheme.primaryLight),
            const SizedBox(width: 4),
            Text("Copy", style: TextStyle(color: isOtp ? VynoraTheme.success : VynoraTheme.primaryLight, fontSize: 10, fontWeight: FontWeight.bold)),
          ]),
        ),
      );

  Widget _buildLiveLogs(AppState appState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(children: [
              const Text("LIVE LOGS", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              if (appState.liveLogs.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: VynoraTheme.success.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                  child: Text("${appState.liveLogs.length}", style: const TextStyle(color: VynoraTheme.success, fontSize: 9, fontWeight: FontWeight.bold)),
                ),
              ],
            ]),
            if (appState.liveLogs.isNotEmpty)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => appState.clearLogs(),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: VynoraTheme.error.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                  child: const Text("Clear", style: TextStyle(color: VynoraTheme.error, fontSize: 9, fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (appState.liveLogs.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 30),
            decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: VynoraTheme.border, width: 1)),
            child: const Center(
              child: Column(children: [
                Icon(Icons.inbox_outlined, color: VynoraTheme.textMuted, size: 32),
                SizedBox(height: 6),
                Text("No OTP yet", style: TextStyle(color: VynoraTheme.textMuted, fontSize: 12)),
              ]),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: appState.liveLogs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (context, i) {
              final log = appState.liveLogs[i];
              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.circular(10), border: Border.all(color: VynoraTheme.border, width: 1)),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(color: VynoraTheme.success.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                      child: const Icon(Icons.check_circle, color: VynoraTheme.success, size: 14),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(log.number, style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'monospace'), overflow: TextOverflow.ellipsis),
                          Text("${log.server} • ${log.time}", style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 9)),
                        ],
                      ),
                    ),
                    Text(log.pureOtp, style: const TextStyle(color: VynoraTheme.success, fontSize: 14, fontWeight: FontWeight.bold, fontFamily: 'monospace', letterSpacing: 2)),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Future<String?> _showPicker({
    required String title,
    required List<Map<String, dynamic>> items,
    required String Function(Map<String, dynamic>) titleBuilder,
    String Function(Map<String, dynamic>)? subtitleBuilder,
    String Function(Map<String, dynamic>)? trailingBuilder,
    Color Function(Map<String, dynamic>)? dotColorBuilder,
    required String Function(Map<String, dynamic>) valueOf,
    String? currentValue,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _VynoraPickerSheet(
        title: title,
        items: items,
        titleBuilder: titleBuilder,
        subtitleBuilder: subtitleBuilder,
        trailingBuilder: trailingBuilder,
        dotColorBuilder: dotColorBuilder,
        valueOf: valueOf,
        currentValue: currentValue,
      ),
    );
  }
}

// ============ PICKER SHEET WIDGET ============
class _VynoraPickerSheet extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> items;
  final String Function(Map<String, dynamic>) titleBuilder;
  final String Function(Map<String, dynamic>)? subtitleBuilder;
  final String Function(Map<String, dynamic>)? trailingBuilder;
  final Color Function(Map<String, dynamic>)? dotColorBuilder;
  final String Function(Map<String, dynamic>) valueOf;
  final String? currentValue;
  const _VynoraPickerSheet({
    required this.title,
    required this.items,
    required this.titleBuilder,
    this.subtitleBuilder,
    this.trailingBuilder,
    this.dotColorBuilder,
    required this.valueOf,
    this.currentValue,
  });
  @override
  State<_VynoraPickerSheet> createState() => _VynoraPickerSheetState();
}

class _VynoraPickerSheetState extends State<_VynoraPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  late List<Map<String, dynamic>> _filtered;

  @override
  void initState() {
    super.initState();
    _filtered = widget.items;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filter(String q) {
    setState(() {
      if (q.isEmpty) {
        _filtered = widget.items;
      } else {
        final s = q.toLowerCase();
        _filtered = widget.items.where((i) =>
            widget.titleBuilder(i).toLowerCase().contains(s) ||
            (widget.subtitleBuilder?.call(i) ?? '').toLowerCase().contains(s) ||
            widget.valueOf(i).toLowerCase().contains(s)).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(color: VynoraTheme.bgCard, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40, height: 4,
            decoration: BoxDecoration(color: VynoraTheme.border, borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
            child: Row(
              children: [
                Expanded(child: Text(widget.title, style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
                IconButton(icon: const Icon(Icons.close, color: VynoraTheme.textSecondary), onPressed: () => Navigator.pop(context)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              onChanged: _filter,
              style: const TextStyle(color: VynoraTheme.textPrimary, fontSize: 13),
              decoration: const InputDecoration(hintText: "Search...", prefixIcon: Icon(Icons.search, color: VynoraTheme.textSecondary, size: 18)),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Text("${_filtered.length} item${_filtered.length > 1 ? 's' : ''}", style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 10)),
          ),
          const Divider(color: VynoraTheme.border, height: 1),
          Expanded(
            child: _filtered.isEmpty
                ? const Center(child: Text("No results", style: TextStyle(color: VynoraTheme.textMuted)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _filtered.length,
                    itemBuilder: (ctx, i) {
                      final item = _filtered[i];
                      final value = widget.valueOf(item);
                      final isSelected = widget.currentValue == value;
                      final dc = widget.dotColorBuilder?.call(item);
                      final sub = widget.subtitleBuilder?.call(item);
                      final tr = widget.trailingBuilder?.call(item);
                      return InkWell(
                        onTap: () => Navigator.pop(context, value),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected ? VynoraTheme.primary.withOpacity(0.1) : null,
                            border: Border(bottom: BorderSide(color: VynoraTheme.border.withOpacity(0.3), width: 0.5)),
                          ),
                          child: Row(
                            children: [
                              if (dc != null) ...[
                                Container(width: 6, height: 6, decoration: BoxDecoration(color: dc, shape: BoxShape.circle)),
                                const SizedBox(width: 10),
                              ],
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(widget.titleBuilder(item), style: TextStyle(color: VynoraTheme.textPrimary, fontSize: 13, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500), overflow: TextOverflow.ellipsis),
                                    if (sub != null && sub.isNotEmpty)
                                      Text(sub, style: const TextStyle(color: VynoraTheme.textMuted, fontSize: 10, fontFamily: 'monospace'), overflow: TextOverflow.ellipsis),
                                  ],
                                ),
                              ),
                              if (tr != null && tr.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(left: 6),
                                  child: Text(tr, style: TextStyle(color: dc ?? VynoraTheme.textMuted, fontSize: 9, fontWeight: FontWeight.bold)),
                                ),
                              if (isSelected) ...[
                                const SizedBox(width: 6),
                                const Icon(Icons.check_circle, color: VynoraTheme.primaryLight, size: 16),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
