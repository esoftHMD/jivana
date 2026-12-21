  // Ambil Data Profil Perusahaan / Akun
  static Future<Map<String, dynamic>> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/profile.php'),
        headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 15));
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal memuat profil: $e'};
    }
  }

  // Simpan Perubahan Profil Perusahaan
  static Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> payload) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    payload['action'] = 'update_profile';

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/profile.php'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['status'] == 'success' && data['nama'] != null) {
        await prefs.setString('user_nama', data['nama'].toString());
      }
      return data;
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal menyimpan profil: $e'};
    }
  }

  // Ganti Username & Password Login
  static Future<Map<String, dynamic>> updateAccount({
    required String username,
    required String passwordLama,
    required String passwordBaru,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/profile.php'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({
          'action': 'update_account',
          'username': username,
          'password_lama': passwordLama,
          'password_baru': passwordBaru,
        }),
      ).timeout(const Duration(seconds: 15));

      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal memperbarui akun: $e'};
    }
  }

  // Ambil Riwayat Trafik untuk Grafik
  static Future<Map<String, dynamic>> getGrafik({
    required String vlan,
    int routerId = 0,
    String range = '1h',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    try {
      final uri = Uri.parse('$baseUrl/grafik.php').replace(queryParameters: {
        'vlan': vlan,
        'router_id': routerId.toString(),
        'range': range,
      });
      final response = await http.get(
        uri,
        headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 15));
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal memuat grafik: $e'};
    }
  }
