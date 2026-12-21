import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';
import 'jivana_logo.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'updater_service.dart';
import 'vlan_detail_sheet.dart';


class MonitoringScreen extends StatefulWidget {
  const MonitoringScreen({super.key});

  @override
  State<MonitoringScreen> createState() => _MonitoringScreenState();
}

class _MonitoringScreenState extends State<MonitoringScreen> {
  String _userNama = '';
  String _userRole = '';
  String _selectedRouter = 'Semua Router';
  Map<String, dynamic> _summary = {};
  List<dynamic> _vlanList = List<dynamic>.empty();
  bool _loading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _fetchData();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _fetchData());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      UpdaterService.cekUpdate(context);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _userNama = prefs.getString('user_nama') ?? 'User';
      _userRole = prefs.getString('user_role') ?? '';
    });
  }

  Future<void> _fetchData() async {
    final res = await ApiService.getMonitoring();
    if (!mounted) return;
    if (res['status'] == 'success') {
      setState(() {
        _summary = res['summary'] as Map<String, dynamic>? ?? {};
        _vlanList = res['data'] as List<dynamic>? ?? List<dynamic>.empty();
        _loading = false;
      });
    } else {
      final msg = res['message']?.toString() ?? '';
      if (msg.contains('Token') || msg.contains('Sesi')) {
        _logout();
      }
    }
  }

  Future<void> _logout() async {
    _timer?.cancel();
    await ApiService.logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  String _formatBps(dynamic rawBps) {
    final bps = (rawBps is num) ? rawBps.toDouble() : double.tryParse(rawBps.toString()) ?? 0;
    if (bps >= 1000000000) return '${(bps / 1000000000).toStringAsFixed(2)} Gbps';
    if (bps >= 1000000) return '${(bps / 1000000).toStringAsFixed(2)} Mbps';
    if (bps >= 1000) return '${(bps / 1000).toStringAsFixed(1)} Kbps';
    return '${bps.toInt()} bps';
  }

  @override
  Widget build(BuildContext context) {
    final Set<String> routerSet = {'Semua Router'};
    for (final item in _vlanList) {
      final rName = (item as Map<String, dynamic>)['nama_router']?.toString() ?? '';
      if (rName.isNotEmpty) routerSet.add(rName);
    }
    final routerOptions = routerSet.toList();
    if (!routerOptions.contains(_selectedRouter)) {
      _selectedRouter = 'Semua Router';
    }

    final filteredVlan = _selectedRouter == 'Semua Router'
        ? _vlanList
        : _vlanList.where((item) => (item as Map<String, dynamic>)['nama_router'] == _selectedRouter).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF6EA7D4),
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const JivanaLogoBox(size: 36, iconSize: 22, borderRadius: 10, isHeaderBadge: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'JIVANA NARA SANTA',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '$_userNama (${_userRole.toUpperCase()})',
                    style: const TextStyle(fontSize: 11, color: Colors.white70),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.manage_accounts_outlined),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
              _loadUserInfo();
            },
            tooltip: 'Profil & Password',
          ),
          IconButton(
            icon: const Icon(Icons.system_update_outlined),
            onPressed: () => UpdaterService.cekUpdate(context, manual: true),
            tooltip: 'Cek Update',
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _fetchData),
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF6EA7D4)))
          : RefreshIndicator(
              onRefresh: _fetchData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF6EA7D4), Color(0xFF4B89BC)]),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('LIVE MONITORING TRAFIK', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
                            Text('${_summary['link_up'] ?? 0} UP / ${_summary['link_down'] ?? 0} DOWN', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Download (RX)', style: TextStyle(color: Colors.white70, fontSize: 12)),
                                  Text(_formatBps(_summary['total_rx']), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Upload (TX)', style: TextStyle(color: Colors.white70, fontSize: 12)),
                                  Text(_formatBps(_summary['total_tx']), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (routerOptions.length > 2) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFDCE8F2)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedRouter,
                          isExpanded: true,
                          icon: const Icon(Icons.router_outlined, color: Color(0xFF3F7EB3)),
                          items: routerOptions.map((r) => DropdownMenuItem<String>(
                            value: r,
                            child: Text(r, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1A4365))),
                          )).toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedRouter = val);
                          },
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  ...filteredVlan.map((item) {
                    final mapItem = item as Map<String, dynamic>;
                    final statusStr = mapItem['status_link']?.toString() ?? 'NO DATA';
                    final isUp = statusStr.toUpperCase() == 'UP';
                    final asnStr = mapItem['daftar_asn']?.toString() ?? '';
                    final routerName = mapItem['nama_router']?.toString() ?? 'Router Utama';

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => VlanDetailSheet.show(context, mapItem),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFDCE8F2)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFEAF3FA),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              'VLAN #${mapItem['vlan']}',
                                              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF255A85), fontSize: 13),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF4F8FB),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: const Color(0xFFDCE8F2)),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.router, size: 12, color: Color(0xFF3F7EB3)),
                                                const SizedBox(width: 4),
                                                Text(
                                                  routerName,
                                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: (isUp ? Colors.green : Colors.red).withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        statusStr,
                                        style: TextStyle(
                                          color: isUp ? Colors.green.shade700 : Colors.red.shade700,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.chevron_right_rounded, size: 18, color: Colors.grey),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  mapItem['daftar_customer']?.toString() ?? '-',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1A4365)),
                                ),
                                if (asnStr.isNotEmpty)
                                  Text(
                                    'ASN: AS$asnStr • ${mapItem['daftar_kategori'] ?? ''}',
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                const Divider(height: 18, color: Color(0xFFEEF6FC)),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'RX: ${_formatBps(mapItem['rx_bps'])}',
                                      style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF3F7EB3), fontSize: 13),
                                    ),
                                    Text(
                                      'TX: ${_formatBps(mapItem['tx_bps'])}',
                                      style: TextStyle(fontWeight: FontWeight.w700, color: Colors.green.shade700, fontSize: 13),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
    );
  }
}
