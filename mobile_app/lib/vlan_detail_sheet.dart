import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'traffic_chart_widget.dart';

class VlanDetailSheet {
  static const _channel = MethodChannel('net.barokaallah.jivana/updater');
  static const String _nomorWaNoc = '62813040599'; // Ganti dengan nomor WhatsApp NOC JIVANA (diawali 62)

  static Future<void> _hubungiNocWhatsApp({
    required String customer,
    required String router,
    required String vlan,
    required String status,
  }) async {
    final pesan = 'Halo Tim NOC JIVANA NARA SANTA,\n\n'
        'Kami memerlukan bantuan teknis untuk jalur berikut:\n'
        '• Perusahaan: $customer\n'
        '• Router POP: $router\n'
        '• VLAN ID: #$vlan\n'
        '• Status Terakhir: $status\n\n'
        'Mohon bantuannya. Terima kasih.';

    const scheme = 'https';
    const host = 'wa' '.' 'me';
    final uri = Uri.parse('$scheme://$host/$_nomorWaNoc').replace(
      queryParameters: {'text': pesan},
    );

    try {
      await _channel.invokeMethod('bukaUrlEksternal', {'url': uri.toString()});
    } catch (_) {}
  }

  static void show(BuildContext context, Map<String, dynamic> item) {
    final vlan = item['vlan']?.toString() ?? '-';
    final router = item['nama_router']?.toString() ?? 'Router Utama';
    final customer = item['daftar_customer']?.toString() ?? '-';
    final kategori = item['daftar_kategori']?.toString() ?? '';
    final asn = item['daftar_asn']?.toString() ?? '';
    final ipv4 = item['daftar_ipv4']?.toString() ?? '';
    final ipv6 = item['daftar_ipv6']?.toString() ?? '';
    final keterangan = item['keterangan']?.toString() ?? '';
    final status = (item['status_link'] ?? 'NO DATA').toString().toUpperCase();
    final isUp = status == 'UP';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6EA7D4),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'VLAN #$vlan',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F8FB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFDCE8F2)),
                        ),
                        child: Text(
                          router,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1A4365)),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: (isUp ? Colors.green : Colors.red).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: isUp ? Colors.green.shade700 : Colors.red.shade700,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                customer,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1A4365)),
              ),
              if (kategori.isNotEmpty || keterangan.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    [kategori, keterangan].where((e) => e.isNotEmpty).join(' • '),
                    style: const TextStyle(fontSize: 12.5, color: Colors.grey),
                  ),
                ),
              const Divider(height: 24, color: Color(0xFFDCE8F2)),
              TrafficChartWidget(
                vlan: vlan,
                routerId: (item['router_id'] as num?)?.toInt() ?? 0,
              ),
              const SizedBox(height: 16),
              const Text(
                'PARAMETER KONFIGURASI JARINGAN',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 0.8),
              ),
              const SizedBox(height: 10),
              if (asn.isNotEmpty)
                _buildCopyRow(ctx, 'Autonomous System (ASN)', 'AS${asn.replaceAll(RegExp(r'^AS', caseSensitive: false), '')}'),
              _buildCopyRow(ctx, 'Alokasi IPv4', ipv4.isNotEmpty ? ipv4 : 'Belum dikonfigurasi', canCopy: ipv4.isNotEmpty),
              _buildCopyRow(ctx, 'Alokasi IPv6', ipv6.isNotEmpty ? ipv6 : 'Belum dikonfigurasi', canCopy: ipv6.isNotEmpty),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final allText = [
                          'Perusahaan: $customer',
                          'Router POP: $router',
                          'VLAN ID: $vlan',
                          if (asn.isNotEmpty) 'ASN: AS$asn',
                          if (ipv4.isNotEmpty) 'IPv4: $ipv4',
                          if (ipv6.isNotEmpty) 'IPv6: $ipv6',
                        ].join('\n');
                        Clipboard.setData(ClipboardData(text: allText));
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Seluruh rincian VLAN & IP berhasil disalin!'),
                            backgroundColor: Color(0xFF3F7EB3),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF3F7EB3),
                        side: const BorderSide(color: Color(0xFF6EA7D4)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.copy_all_rounded, size: 18),
                      label: const Text('Salin Info', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _hubungiNocWhatsApp(
                          customer: customer,
                          router: router,
                          vlan: vlan,
                          status: status,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.support_agent_rounded, size: 18),
                      label: const Text('Hubungi NOC', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  static Widget _buildCopyRow(BuildContext context, String label, String value, {bool canCopy = true}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F8FB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDCE8F2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                    color: canCopy ? const Color(0xFF1A4365) : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          if (canCopy)
            IconButton(
              icon: const Icon(Icons.copy_rounded, size: 18, color: Color(0xFF3F7EB3)),
              tooltip: 'Salin $label',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$label disalin: $value'),
                    duration: const Duration(seconds: 2),
                    backgroundColor: const Color(0xFF3F7EB3),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
