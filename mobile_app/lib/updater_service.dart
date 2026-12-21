import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

class UpdaterService {
  static const _channel = MethodChannel('net.barokaallah.jivana/updater');

  static String get _releaseApiUrl {
    const scheme = 'https';
    const host = 'api' '.' 'github' '.' 'com';
    return '$scheme://$host/repos/esoftHMD/jivana/releases/latest';
  }

  static Future<void> cekUpdate(BuildContext context, {bool manual = false}) async {
    try {
      final info = await PackageInfo.fromPlatform();
      final currentVersion = info.version;
      final currentCode = int.tryParse(currentVersion.replaceAll(RegExp(r'\D'), '')) ?? 0;

      String rawJson = '';
      try {
        rawJson = await _channel.invokeMethod<String>('ambilJsonGithub', {'url': _releaseApiUrl}) ?? '';
      } catch (_) {}

      if (rawJson.trim().isEmpty || !rawJson.trim().startsWith('{')) {
        final res = await http.get(
          Uri.parse(_releaseApiUrl),
          headers: {
            'User-Agent': 'JIVANA-Android-App',
            'Accept': 'application/vnd.github+json',
          },
        ).timeout(const Duration(seconds: 10));

        if (res.statusCode == 200) {
          rawJson = res.body;
        } else {
          throw Exception('HTTP ${res.statusCode} dari GitHub (pastikan repo Public)');
        }
      }

      final rilis = jsonDecode(rawJson) as Map<String, dynamic>;
      final assets = rilis['assets'] as List<dynamic>? ?? List<dynamic>.empty();

      Map<String, dynamic>? asetApk;
      for (final item in assets) {
        final mapA = item as Map<String, dynamic>;
        final name = (mapA['name'] ?? '').toString().toLowerCase();
        if (name.endsWith('.apk')) {
          asetApk = mapA;
          break;
        }
      }

      if (asetApk == null) {
        if (manual && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('File APK belum tersedia di rilis terbaru GitHub.')),
          );
        }
        return;
      }

      final sumberVersi = (rilis['tag_name'] ?? asetApk['name']).toString();
      final matchVer = RegExp(r'(\d+\.\d+(?:\.\d+)?)').firstMatch(sumberVersi);
      final latestVersion = matchVer != null
          ? matchVer.group(1)!
          : sumberVersi.replaceFirst(RegExp(r'^v', caseSensitive: false), '');
      final latestCode = int.tryParse(latestVersion.replaceAll(RegExp(r'\D'), '')) ?? 0;

      if (latestCode > currentCode) {
        final apkUrl = (asetApk['browser_download_url'] ?? '').toString();
        final catatan = (rilis['body'] ?? 'Pembaruan otomatis versi $latestVersion telah tersedia.').toString();

        if (!context.mounted) return;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: Text(
              '🔄 Update JIVANA v$latestVersion',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Color(0xFF1A4365)),
            ),
            content: Text(
              'Versi terpasang: v$currentVersion\nVersi terbaru: v$latestVersion\n\nCatatan Pembaruan:\n$catatan',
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
                    'version': latestVersion,
                  });
                },
                icon: const Icon(Icons.system_update, size: 18),
                label: const Text('Unduh & Pasang'),
              ),
            ],
          ),
        );
      } else if (manual && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Aplikasi JIVANA sudah versi paling baru (v$currentVersion).')),
        );
      }
    } catch (e) {
      if (manual && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memeriksa update dari GitHub: $e')),
        );
      }
    }
  }
}
