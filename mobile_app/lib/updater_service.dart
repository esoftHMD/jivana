import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

class UpdaterService {
  static const _channel = MethodChannel('net.barokaallah.jivana/updater');
  static const String _releaseApiUrl = 'https://github.com/esoftHMD/jivana';

  static Future<void> cekUpdate(BuildContext context, {bool manual = false}) async {
    try {
      final info = await PackageInfo.fromPlatform();
      final currentVersion = info.version; // contoh: "1.0.0"

      final res = await http.get(
        Uri.parse(_releaseApiUrl),
        headers: {
          'User-Agent': 'JIVANA-Android-App',
          'Accept': 'application/vnd.github+json',
        },
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode != 200) {
        if (manual && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Belum ada rilis versi baru di GitHub.')),
          );
        }
        return;
      }

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final tagName = (data['tag_name'] ?? '').toString().replaceAll(RegExp(r'^v', caseSensitive: false), '');
      final assets = data['assets'] as List<dynamic>? ?? [];

      String apkUrl = '';
      for (final asset in assets) {
        final name = (asset['name'] ?? '').toString().toLowerCase();
        if (name.endsWith('.apk')) {
          apkUrl = (asset['browser_download_url'] ?? '').toString();
          break;
        }
      }

      if (tagName.isNotEmpty && apkUrl.isNotEmpty && _isNewerVersion(tagName, currentVersion)) {
        if (!context.mounted) return;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: Text('Pembaruan Tersedia (v$tagName)', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A4365))),
            content: Text(
              'Versi baru aplikasi JIVANA v$tagName telah tersedia (versi Anda: v$currentVersion).\n\n'
              'Catatan Rilis:\n${data['body'] ?? 'Perbaikan performa & fitur.'}',
              style: const TextStyle(fontSize: 13),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Nanti Saja', style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6EA7D4),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _channel.invokeMethod('downloadAndInstall', {
                    'url': apkUrl,
                    'version': tagName,
                  });
                },
                icon: const Icon(Icons.system_update, size: 18),
                label: const Text('Update Sekarang'),
              ),
            ],
          ),
        );
      } else if (manual && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Aplikasi sudah menggunakan versi terbaru (v$currentVersion).')),
        );
      }
    } catch (_) {
      if (manual && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memeriksa pembaruan.')),
        );
      }
    }
  }

  static bool _isNewerVersion(String latest, String current) {
    final lParts = latest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final cParts = current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (int i = 0; i < 3; i++) {
      final l = i < lParts.length ? lParts[i] : 0;
      final c = i < cParts.length ? cParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    return false;
  }
}
