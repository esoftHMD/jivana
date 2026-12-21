import 'package:flutter/material.dart';
import 'api_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _namaCtrl     = TextEditingController();
  final _picCtrl      = TextEditingController();
  final _kontakCtrl   = TextEditingController();
  final _alamatCtrl   = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _passLamaCtrl = TextEditingController();
  final _passBaruCtrl = TextEditingController();
  final _passKonfCtrl = TextEditingController();

  String _userType = 'customer';
  String _kategori = '';
  String _status   = '';
  bool _loading    = true;
  bool _savingProf = false;
  bool _savingAkun = false;
  bool _obscure    = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _picCtrl.dispose();
    _kontakCtrl.dispose();
    _alamatCtrl.dispose();
    _usernameCtrl.dispose();
    _passLamaCtrl.dispose();
    _passBaruCtrl.dispose();
    _passKonfCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final res = await ApiService.getProfile();
    if (!mounted) return;
    if (res['status'] == 'success') {
      final data = res['data'] as Map<String, dynamic>? ?? {};
      setState(() {
        _userType          = res['user_type']?.toString() ?? 'customer';
        _namaCtrl.text     = data['nama']?.toString() ?? '';
        _picCtrl.text      = data['penanggung_jawab']?.toString() ?? '';
        _kontakCtrl.text   = data['kontak']?.toString() ?? '';
        _alamatCtrl.text   = data['alamat']?.toString() ?? '';
        _usernameCtrl.text = data['username']?.toString() ?? '';
        _kategori          = data['kategori']?.toString() ?? '';
        _status            = data['status']?.toString() ?? '';
        _loading           = false;
      });
    } else {
      setState(() => _loading = false);
      _showMsg(res['message']?.toString() ?? 'Gagal memuat profil', isError: true);
    }
  }

  void _showMsg(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red.shade600 : const Color(0xFF3F7EB3),
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (_namaCtrl.text.trim().isEmpty) {
      _showMsg('Nama perusahaan / lengkap wajib diisi.', isError: true);
      return;
    }
    setState(() => _savingProf = true);

    final res = await ApiService.updateProfile({
      'nama': _namaCtrl.text.trim(),
      'penanggung_jawab': _picCtrl.text.trim(),
      'kontak': _kontakCtrl.text.trim(),
      'alamat': _alamatCtrl.text.trim(),
    });

    if (!mounted) return;
    setState(() => _savingProf = false);
    _showMsg(res['message']?.toString() ?? 'Tersimpan', isError: res['status'] != 'success');
  }

  Future<void> _saveAccount() async {
    if (_usernameCtrl.text.trim().isEmpty || _passLamaCtrl.text.isEmpty) {
      _showMsg('Username dan password saat ini wajib diisi.', isError: true);
      return;
    }
    if (_passBaruCtrl.text.isNotEmpty && _passBaruCtrl.text != _passKonfCtrl.text) {
      _showMsg('Konfirmasi password baru tidak cocok.', isError: true);
      return;
    }

    setState(() => _savingAkun = true);
    final res = await ApiService.updateAccount(
      username: _usernameCtrl.text.trim(),
      passwordLama: _passLamaCtrl.text,
      passwordBaru: _passBaruCtrl.text,
    );

    if (!mounted) return;
    setState(() => _savingAkun = false);

    if (res['status'] == 'success') {
      _passLamaCtrl.clear();
      _passBaruCtrl.clear();
      _passKonfCtrl.clear();
      _showMsg(res['message']?.toString() ?? 'Akun diperbarui!');
    } else {
      _showMsg(res['message']?.toString() ?? 'Gagal memperbarui akun', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCustomer = _userType == 'customer';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF6EA7D4),
        foregroundColor: Colors.white,
        title: Text(
          isCustomer ? 'Profil Perusahaan & Akun' : 'Profil Admin & Akun',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF6EA7D4)))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // KARTU 1: EDIT DATA PERUSAHAAN / PROFIL
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFDCE8F2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: const Color(0xFFEAF3FA), borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.business_rounded, color: Color(0xFF3F7EB3), size: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isCustomer ? 'Data Profil Perusahaan' : 'Data Profil Pengguna',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1A4365)),
                                ),
                                if (isCustomer && _kategori.isNotEmpty)
                                  Text('Layanan $_kategori • $_status', style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24, color: Color(0xFFEEF6FC)),
                      TextField(
                        controller: _namaCtrl,
                        decoration: InputDecoration(
                          labelText: isCustomer ? 'Nama Perusahaan / Instansi' : 'Nama Lengkap',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      if (isCustomer) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _picCtrl,
                          decoration: InputDecoration(
                            labelText: 'Penanggung Jawab (PIC)',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _kontakCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: 'Nomor Kontak / WhatsApp NOC',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _alamatCtrl,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: 'Alamat Lengkap / Lokasi POP',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: ElevatedButton.icon(
                          onPressed: _savingProf ? null : _saveProfile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6EA7D4),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.save_rounded, size: 18),
                          label: Text(_savingProf ? 'Menyimpan...' : 'Simpan Data Profil', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // KARTU 2: GANTI USERNAME & PASSWORD
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFDCE8F2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF3FA),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.lock_reset_rounded, color: Color(0xFF3F7EB3), size: 20),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Ganti Username & Password',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1A4365)),
                          ),
                        ],
                      ),
                      const Divider(height: 24, color: Color(0xFFEEF6FC)),
                      TextField(
                        controller: _usernameCtrl,
                        decoration: InputDecoration(
                          labelText: 'Username Login',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passLamaCtrl,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'Password Saat Ini (Wajib)',
                          suffixIcon: IconButton(
                            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passBaruCtrl,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'Password Baru (Kosongkan jika tetap)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passKonfCtrl,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'Ulangi Password Baru',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: ElevatedButton.icon(
                          onPressed: _savingAkun ? null : _saveAccount,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A4365),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.key_rounded, size: 18),
                          label: Text(
                            _savingAkun ? 'Memperbarui...' : 'Perbarui Username & Password',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
