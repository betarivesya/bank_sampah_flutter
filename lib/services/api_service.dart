import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_file_dialog/flutter_file_dialog.dart';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/jenis_sampah_model.dart';
import '../models/setoran_model.dart';
import '../models/laporan_penyerahan_induk_model.dart';
import '../models/petugas_page.dart';

class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.161.105.93:8000/api',
  );
  static const Duration _authRequestTimeout = Duration(seconds: 15);

  static String? _authToken;
  static String? _sessionCookie;
  static String? _currentUserRole;

  static Map<String, dynamic>? _currentUser;

  static String? get currentUserRole => _currentUserRole;

  static String get currentUserEmail {
    return _currentUser?['email']?.toString() ?? '';
  }

  // Cek apakah pengguna adalah Super Admin
  static bool get isSuperadmin {
    final value = _currentUser?['is_superadmin'];

    return value == true ||
        value == 1 ||
        value?.toString() == '1';
  }


  // ==========================================================
  // HEADER DAN SESSION
  // ==========================================================

  static Map<String, String> _headers({bool json = false}) {
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (_authToken != null && _authToken!.isNotEmpty)
        'Authorization': 'Bearer $_authToken',
      if (_sessionCookie != null && _sessionCookie!.isNotEmpty)
        'Cookie': _sessionCookie!,
    };
  }

  static void clearSession() {
    _authToken = null;
    _sessionCookie = null;
    _currentUser = null;
    _currentUserRole = null;
  }

  // ==========================================================
  // HELPER RESPONSE
  // ==========================================================

  static Map<String, dynamic> _decodeMap(String body) {
    final decoded = jsonDecode(body);
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    return <String, dynamic>{};
  }

  static String _errorMessage(Map<String, dynamic> data, String fallback) {
    final errors = data['errors'];

    if (errors is Map && errors.isNotEmpty) {
      final firstError = errors.values.first;
      if (firstError is List && firstError.isNotEmpty) {
        return firstError.first.toString();
      }
    }

    return data['message']?.toString() ?? fallback;
  }

  // ==========================================================
  // LOGIN
  // ==========================================================

  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    try {
      clearSession();

      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'email': email, 'password': password}),
      );

      print('LOGIN STATUS: ${response.statusCode}');

      final data = _decodeMap(response.body);

      if (response.statusCode == 200) {
        final nestedData = data['data'];

        final token =
            data['token'] ??
            data['access_token'] ??
            (nestedData is Map
                ? nestedData['token'] ?? nestedData['access_token']
                : null);

        _authToken = token?.toString();

        // Simpan cookie session jika tersedia.
        final setCookie = response.headers['set-cookie'];

        if (setCookie != null && setCookie.isNotEmpty) {
          final cookies = RegExp(r'(?:^|,\s*)([A-Za-z0-9_%-]+=[^;,]+)')
              .allMatches(setCookie)
              .map((match) => match.group(1)!)
              .toList();

          _sessionCookie = cookies.join('; ');
        }

        // Ambil data user dari response.
        final user =
            data['user'] ?? (nestedData is Map ? nestedData['user'] : null);

        // Simpan seluruh data user.
        _currentUser = user is Map ? Map<String, dynamic>.from(user) : null;
        print('USER KEYS: ${_currentUser?.keys.toList()}');
        print('USER ROLE: ${_currentUser?['role']}');
        print('IS SUPERADMIN: ${_currentUser?['is_superadmin']}');
        print('IS SUPERADMIN TYPE: ${_currentUser?['is_superadmin'].runtimeType}');
        print('IS SUPERADMIN GETTER: $isSuperadmin');

        // Simpan role user.
        _currentUserRole = _currentUser?['role']?.toString().toLowerCase();

        return {
          'success': true,
          'message': data['message'],
          'user': _currentUser,
          'token': _authToken,
        };
      }

      clearSession();

      return {'success': false, 'message': data['message'] ?? 'Login gagal'};
    } catch (e) {
      clearSession();

      print('LOGIN ERROR: $e');

      return {'success': false, 'message': 'Tidak dapat terhubung ke server'};
    }
  }

  // ==========================================================
  // LOGIN GOOGLE
  // ==========================================================

  static Future<Map<String, dynamic>> loginGoogle(String idToken) async {
    if (idToken.trim().isEmpty) {
      return {
        'success': false,
        'message': 'ID Token Google tidak valid.',
      };
    }

    try {
      clearSession();

      final response = await http.post(
        Uri.parse('$baseUrl/login/google'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'id_token': idToken}),
      ).timeout(_authRequestTimeout);

      debugPrint('GOOGLE LOGIN STATUS: ${response.statusCode}');

      final data = _decodeMap(response.body);

      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data['success'] == true) {
        final nestedData = data['data'];

        final token =
            data['token'] ??
            data['access_token'] ??
            (nestedData is Map
                ? nestedData['token'] ?? nestedData['access_token']
                : null);

        _authToken = token?.toString();

        if (_authToken == null || _authToken!.isEmpty) {
          clearSession();
          return {
            'success': false,
            'message': 'Server tidak mengembalikan token sesi.',
          };
        }

        // Ambil data user dari response.
        final user =
            data['user'] ?? (nestedData is Map ? nestedData['user'] : null);

        // Simpan seluruh data user.
        _currentUser = user is Map ? Map<String, dynamic>.from(user) : null;

        // Simpan role user.
        _currentUserRole = _currentUser?['role']?.toString().toLowerCase();

        return {
          'success': true,
          'message': data['message'],
          'user': _currentUser,
          'token': _authToken,
          'requires_password_setup':
              _currentUser?['requires_password_setup'] == true,
        };
      }

      clearSession();

      return {
        'success': false,
        'message': _errorMessage(data, 'Login Google gagal'),
      };
    } catch (e) {
      clearSession();

      debugPrint('GOOGLE LOGIN ERROR: $e');

      return {'success': false, 'message': 'Tidak dapat terhubung ke server'};
    }
  }

  // ==========================================================
  // LUPA PASSWORD - OTP
  // ==========================================================

  // MEMINTA KODE OTP KE EMAIL
  static Future<Map<String, dynamic>> requestPasswordOtp({
    required String email,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/forgot-password'),
        headers: _headers(json: true),
        body: jsonEncode({'email': email.trim()}),
      );

      final data = _decodeMap(response.body);

      if (response.statusCode == 200 && data['success'] != false) {
        return {
          'success': true,
          'message': data['message'] ?? 'Kode OTP berhasil dikirim.',
        };
      }

      return {
        'success': false,
        'message': _errorMessage(data, 'Gagal mengirim kode OTP.'),
      };
    } catch (e) {
      debugPrint('REQUEST OTP ERROR: $e');
      return {'success': false, 'message': 'Tidak dapat terhubung ke server.'};
    }
  }

  // VERIFIKASI KODE OTP
  static Future<Map<String, dynamic>> verifyPasswordOtp({
    required String email,
    required String otp,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/verify-otp'),
        headers: _headers(json: true),
        body: jsonEncode({'email': email.trim(), 'otp': otp.trim()}),
      );

      final data = _decodeMap(response.body);

      if (response.statusCode == 200 && data['success'] != false) {
        return {
          'success': true,
          'message': data['message'] ?? 'Kode OTP berhasil diverifikasi.',
        };
      }

      return {
        'success': false,
        'message': _errorMessage(data, 'Kode OTP tidak valid.'),
      };
    } catch (e) {
      debugPrint('VERIFY OTP ERROR: $e');
      return {'success': false, 'message': 'Tidak dapat terhubung ke server.'};
    }
  }

  // SIMPAN PASSWORD BARU
  static Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String otp,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/reset-password'),
        headers: _headers(json: true),
        body: jsonEncode({
          'email': email.trim(),
          'otp': otp.trim(),
          'password': password,
          'password_confirmation': passwordConfirmation,
        }),
      );

      final data = _decodeMap(response.body);

      if (response.statusCode == 200 && data['success'] != false) {
        return {
          'success': true,
          'message': data['message'] ?? 'Password berhasil diperbarui.',
        };
      }

      return {
        'success': false,
        'message': _errorMessage(data, 'Gagal mengubah password.'),
      };
    } catch (e) {
      debugPrint('RESET PASSWORD ERROR: $e');
      return {'success': false, 'message': 'Tidak dapat terhubung ke server.'};
    }
  }

  // ==========================================================
  // DASHBOARD ADMIN
  // ==========================================================

  static Future<Map<String, dynamic>> getAdminDashboard() async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/dashboard'),
      headers: _headers(),
    );

    final data = _decodeMap(response.body);

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data['data'] ?? {});
    }

    throw Exception(data['message'] ?? 'Gagal mengambil dashboard admin');
  }

  static Future<Map<String, dynamic>> getAdminKeuangan({
    Map<String, String> filters = const {},
  }) async {
    final uri = Uri.parse('$baseUrl/admin/keuangan')
        .replace(queryParameters: filters.isEmpty ? null : filters);
    final response = await http.get(uri, headers: _headers());
    final data = _decodeMap(response.body);

    if (response.statusCode == 200) {
      return data;
    }

    throw Exception(
      _errorMessage(data, 'Gagal mengambil data keuangan admin.'),
    );
  }

  static Future<Map<String, dynamic>> storeAdminKeuangan({
    required String jenisTransaksi,
    required String kategori,
    required String tanggalTransaksi,
    required String keterangan,
    String? nominal,
    List<Map<String, dynamic>> detailPenjualan = const [],
    Uint8List? buktiBytes,
    String? buktiNamaFile,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/admin/keuangan'),
    );
    request.headers.addAll(_headers());
    request.fields.addAll({
      'jenis_transaksi': jenisTransaksi,
      'kategori': kategori,
      'tanggal_transaksi': tanggalTransaksi,
      if (keterangan.trim().isNotEmpty) 'keterangan': keterangan.trim(),
      if (nominal != null && nominal.trim().isNotEmpty)
        'nominal': nominal.trim(),
    });

    for (var index = 0; index < detailPenjualan.length; index++) {
      final detail = detailPenjualan[index];
      request.fields['detail_penjualan[$index][id_jenis_sampah]'] =
          detail['id_jenis_sampah'].toString();
      request.fields['detail_penjualan[$index][berat_kg]'] = detail['berat_kg']
          .toString();
      request.fields['detail_penjualan[$index][harga_per_kg]'] =
          detail['harga_per_kg'].toString();
    }

    if (buktiBytes != null) {
      final fileName = buktiNamaFile;
      if (fileName == null || fileName.trim().isEmpty) {
        throw Exception('Nama file bukti transaksi tidak tersedia.');
      }

      final extension = fileName.split('.').last.toLowerCase();
      final contentType = switch (extension) {
        'jpg' || 'jpeg' => MediaType('image', 'jpeg'),
        'png' => MediaType('image', 'png'),
        'pdf' => MediaType('application', 'pdf'),
        _ => throw Exception('Format bukti harus JPG, JPEG, PNG, atau PDF.'),
      };

      request.files.add(
        http.MultipartFile.fromBytes(
          'bukti_transaksi',
          buktiBytes,
          filename: fileName,
          contentType: contentType,
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    final data = _decodeMap(response.body);

    if (response.statusCode == 201) {
      return data;
    }

    throw Exception(_errorMessage(data, 'Gagal mencatat transaksi keuangan.'));
  }

  // ==========================================================
  // PENGATURAN AKUN SUPERADMIN
  // ==========================================================

  static Future<Map<String, dynamic>> updateSuperadminEmail({
    required String email,
    required String currentPassword,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/superadmin/account/email'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          if (_authToken != null) 'Authorization': 'Bearer $_authToken',
        },
        body: jsonEncode({
          'email': email.trim(),
          'current_password': currentPassword,
        }),
      );

      final data = _decodeMap(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        // Perbarui email di data user lokal.
        if (_currentUser != null) {
          _currentUser!['email'] = data['user']?['email'] ?? email.trim();
        }

        return {
          'success': true,
          'message': data['message'] ?? 'Email berhasil diperbarui.',
          'user': data['user'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Gagal memperbarui email.',
      };
    } catch (e) {
      print('UPDATE SUPERADMIN EMAIL ERROR: $e');

      return {'success': false, 'message': 'Tidak dapat terhubung ke server.'};
    }
  }

  static Future<Map<String, dynamic>> updateSuperadminPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/superadmin/account/password'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          if (_authToken != null) 'Authorization': 'Bearer $_authToken',
        },
        body: jsonEncode({
          'current_password': currentPassword,
          'password': newPassword,
          'password_confirmation': newPassword,
        }),
      );

      final data = _decodeMap(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Password berhasil diperbarui.',
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Gagal memperbarui password.',
      };
    } catch (e) {
      print('UPDATE SUPERADMIN PASSWORD ERROR: $e');

      return {'success': false, 'message': 'Tidak dapat terhubung ke server.'};
    }
  }

  // ==========================================================
  // JENIS SAMPAH
  // ==========================================================

  static Future<List<JenisSampah>> getJenisSampah() async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/jenis-sampah?t=${DateTime.now().millisecondsSinceEpoch}',
      ),
      headers: {
        ..._headers(),
        'Cache-Control': 'no-cache',
        'Pragma': 'no-cache',
      },
    );

    debugPrint('JENIS SAMPAH URL: ${response.request?.url}');
    debugPrint('JENIS SAMPAH STATUS: ${response.statusCode}');
    debugPrint('JENIS SAMPAH RESPONSE: ${response.body}');

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);

      final dataAktif = data.where((item) {
        final status = item['status'];
        return status == 1 || status == true || status?.toString() == '1';
      }).toList();

      return dataAktif
          .map((item) => JenisSampah.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }

    throw Exception('Gagal mengambil data jenis sampah');
  }

  static Future<List<JenisSampah>> getSemuaJenisSampah() async {


    final response = await http.get(
      Uri.parse(
        '$baseUrl/jenis-sampah?t=${DateTime.now().millisecondsSinceEpoch}',
      ),
      headers: {
        ..._headers(),
        'Cache-Control': 'no-cache',
        'Pragma': 'no-cache',
      },
    );

    debugPrint('SEMUA JENIS STATUS: ${response.statusCode}');
    debugPrint('SEMUA JENIS RESPONSE: ${response.body}');

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);

      final hasil = data
          .map((item) => JenisSampah.fromJson(
                Map<String, dynamic>.from(item),
              ))
          .toList();

      debugPrint('JUMLAH DATA: ${hasil.length}');

      for (final item in hasil) {
        debugPrint(
          'NAMA: ${item.namaSampah} | STATUS: ${item.status}',
        );
      }

      return hasil;
    }

    throw Exception('Gagal mengambil data jenis sampah');
  }

  static Future<bool> tambahJenisSampah({
    required String namaSampah,
    required double hargaPerGram,
    required bool status,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/jenis-sampah-dengan-harga'),
      headers: _headers(json: true),
      body: jsonEncode({
        'nama_sampah': namaSampah,
        'harga_per_gram': hargaPerGram,
        'status': status,
      }),
    );

    if (response.statusCode == 201) return true;

    throw Exception(
      _errorMessage(
        _decodeMap(response.body),
        'Gagal menambahkan jenis sampah',
      ),
    );
  }

  static Future<bool> updateJenisSampah({
    required String id,
    required String namaSampah,
    required double hargaPerGram,
    required bool status,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/jenis-sampah/$id'),
      headers: _headers(json: true),
      body: jsonEncode({
        'nama_sampah': namaSampah,
        'harga_per_gram': hargaPerGram,
        'status': status,
      }),
    );

    if (response.statusCode == 200) return true;

    throw Exception(
      _errorMessage(
        _decodeMap(response.body),
        'Gagal memperbarui jenis sampah',
      ),
    );
  }

  static Future<bool> deleteJenisSampah({
    required String idJenisSampah,
    String? idHarga,
  }) async {
    final url = idHarga != null
        ? '$baseUrl/harga-sampah/$idHarga'
        : '$baseUrl/jenis-sampah/$idJenisSampah';

    final response = await http.delete(Uri.parse(url), headers: _headers());

    if (response.statusCode == 200) return true;

    throw Exception(
      _errorMessage(_decodeMap(response.body), 'Gagal menghapus jenis sampah'),
    );
  }

  // ==========================================================
  // HARGA SAMPAH
  // ==========================================================

  static Future<List<dynamic>> getHargaSampah() async {
    final url = Uri.parse('$baseUrl/nasabah/harga-sampah');

    try {
      debugPrint('===== DEBUG HARGA SAMPAH =====');
      debugPrint('URL: $url');
      debugPrint('Token tersedia: ${_authToken != null}');

      final response = await http.get(url, headers: _headers());

      debugPrint('STATUS CODE: ${response.statusCode}');
      debugPrint('RESPONSE BODY: ${response.body}');

      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }

      final decoded = jsonDecode(response.body);

      if (decoded is List) {
        return decoded;
      }

      if (decoded is Map && decoded['data'] is List) {
        return decoded['data'];
      }

      throw Exception('Format respons harga sampah tidak sesuai.');
    } catch (e) {
      debugPrint('ERROR GET HARGA SAMPAH: $e');
      rethrow;
    }
  }

  static Future<bool> tambahHargaSampah(
    String idJenisSampah,
    double hargaPerKg,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/harga-sampah'),
      headers: _headers(json: true),
      body: jsonEncode({
        'id_jenis_sampah': idJenisSampah,
        'harga_per_kg': hargaPerKg,
      }),
    );

    if (response.statusCode == 201) return true;

    throw Exception(
      _errorMessage(
        _decodeMap(response.body),
        'Gagal menambahkan harga sampah',
      ),
    );
  }

  static Future<bool> updateHargaSampah(String idHarga, double hargaPerKg) async {
    final response = await http.put(
      Uri.parse('$baseUrl/harga-sampah/$idHarga'),
      headers: _headers(json: true),
      body: jsonEncode({'harga_per_kg': hargaPerKg}),
    );

    if (response.statusCode == 200) return true;

    throw Exception(
      _errorMessage(
        _decodeMap(response.body),
        'Gagal memperbarui harga sampah',
      ),
    );
  }

  static Future<bool> deleteHargaSampah(String idHarga) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/harga-sampah/$idHarga'),
      headers: _headers(),
    );

    if (response.statusCode == 200) return true;

    throw Exception(
      _errorMessage(_decodeMap(response.body), 'Gagal menghapus harga sampah'),
    );
  }

  // ==========================================================
  // MANAJEMEN PENGGUNA
  // ==========================================================


  static Future<List<Map<String, dynamic>>> getPengguna() async {
    final response = await http.get(
      Uri.parse('$baseUrl/pengguna?t=${DateTime.now().millisecondsSinceEpoch}'),
      headers: {
        ..._headers(),
        'Cache-Control': 'no-cache',
        'Pragma': 'no-cache',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal mengambil data pengguna');
    }

    final List<dynamic> data = jsonDecode(response.body);

    return data.map<Map<String, dynamic>>((item) {
      final map = Map<String, dynamic>.from(item);

      return {
        'id': map['id']?.toString() ?? '',
        'nama': map['nama']?.toString() ?? '',
        'email': map['email']?.toString() ?? '',
        'telepon': map['telepon']?.toString() ?? '-',
        'role': _formatRole(map['role']?.toString() ?? ''),
        'status': map['status'] == true ||
            map['status'] == 1 ||
            ['1', 'true', 'active', 'aktif'].contains(
              map['status']?.toString().toLowerCase(),
            ),
        'protected':
            map['protected'] == true || map['protected'].toString() == '1',
      };
    }).toList();
  }


  static String _formatRole(String role) {
    switch (role.toLowerCase()) {
      case 'superadmin':
        return 'Superadmin';
      case 'admin':
        return 'Admin';
      case 'petugas':
        return 'Petugas';
      case 'nasabah':
        return 'Nasabah';
      default:
        return role;
    }
  }

  static Future<Map<String, dynamic>> tambahPengguna({
    required String nama,
    required String telepon,
    required String email,
    required String password,
    required String role,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/pengguna'),
      headers: _headers(json: true),
      body: jsonEncode({
        'name': nama.trim(),
        'no_telepon': telepon.trim(),
        'email': email.trim(),
        'password': password,
        'role': role.toLowerCase(),
      }),
    );

    final data = _decodeMap(response.body);

    if (response.statusCode == 200 || response.statusCode == 201) {
      return {
        'success': true,
        'message': data['message'] ?? 'Pengguna berhasil disimpan.',
        'data': data['data'],
      };
    }

    throw Exception(
      _errorMessage(data, 'Gagal menambahkan pengguna'),
    );
  }

  static Future<bool> updatePengguna({
    required String id,
    required String nama,
    required String telepon,
    required String role,
    required bool status,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/pengguna/$id'),
      headers: _headers(json: true),
      body: jsonEncode({
        'name': nama.trim(),
        'no_telepon': telepon.trim(),
        'role': role.toLowerCase(),
        'status': status,
      }),
    );

    print('UPDATE URL: ${response.request?.url}');
    print('UPDATE STATUS: ${response.statusCode}');
    print('UPDATE BODY: ${response.body}');

    if (response.statusCode == 200) return true;

    throw Exception(
      _errorMessage(_decodeMap(response.body), 'Gagal memperbarui pengguna'),
    );
  }

  static Future<bool> deletePengguna(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/pengguna/$id'),
      headers: _headers(),
    );

    print('DELETE URL: ${response.request?.url}');
    print('DELETE STATUS: ${response.statusCode}');
    print('DELETE BODY: ${response.body}');

    if (response.statusCode == 200) return true;

    throw Exception(
      _errorMessage(_decodeMap(response.body), 'Gagal menghapus pengguna'),
    );
  }

  // ==========================================================
  // NOTIFIKASI ADMIN
  // ==========================================================

  static Future<Map<String, dynamic>> getNotifikasiAdmin() async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/admin/notifikasi'
        '?t=${DateTime.now().millisecondsSinceEpoch}',
      ),
      headers: {..._headers(), 'Cache-Control': 'no-cache'},
    );

    final decoded = _decodeMap(response.body);

    if (response.statusCode == 200) return decoded;

    throw Exception(decoded['message'] ?? 'Gagal mengambil notifikasi admin.');
  }

  static Future<bool> tandaiNotifikasiAdminDibaca(String idNotifikasi) async {
    final response = await http.put(
      Uri.parse('$baseUrl/admin/notifikasi/$idNotifikasi/dibaca'),
      headers: _headers(json: true),
    );

    if (response.statusCode == 200) return true;

    throw Exception(
      _errorMessage(_decodeMap(response.body), 'Gagal menandai notifikasi'),
    );
  }

  static Future<bool> tandaiSemuaNotifikasiAdminDibaca() async {
    final response = await http.put(
      Uri.parse('$baseUrl/admin/notifikasi/dibaca-semua'),
      headers: _headers(json: true),
    );

    if (response.statusCode == 200) return true;

    throw Exception(
      _errorMessage(
        _decodeMap(response.body),
        'Gagal memperbarui notifikasi admin.',
      ),
    );
  }

  // ==========================================================
  // DASHBOARD PETUGAS
  // ==========================================================

  static Future<Map<String, dynamic>> getPetugasDashboard({
    String? bulan,
  }) async {
    final uri = Uri.parse('$baseUrl/petugas/dashboard')
        .replace(queryParameters: {if (bulan != null) 'bulan': bulan});

    final response = await http.get(uri, headers: _headers());

    final data = _decodeMap(response.body);

    debugPrint('PETUGAS DASHBOARD STATUS: ${response.statusCode}');
    debugPrint('PETUGAS DASHBOARD RESPONSE: ${response.body}');

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data['data'] ?? {});
    }

    throw Exception(data['message'] ?? 'Gagal mengambil dashboard petugas');
  }

  // ==========================================================
  // NOTIFIKASI PETUGAS
  // ==========================================================

  static Future<Map<String, dynamic>> getNotifikasiPetugas() async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/petugas/notifikasi'
        '?t=${DateTime.now().millisecondsSinceEpoch}',
      ),
      headers: {
        ..._headers(),
        'Cache-Control': 'no-cache',
        'Pragma': 'no-cache',
      },
    );

    final decoded = _decodeMap(response.body);

    if (response.statusCode == 200) {
      return decoded;
    }

    throw Exception(
      _errorMessage(decoded, 'Gagal mengambil notifikasi petugas.'),
    );
  }

  static Future<bool> tandaiNotifikasiPetugasDibaca(String idNotifikasi) async {
    final response = await http.put(
      Uri.parse('$baseUrl/petugas/notifikasi/$idNotifikasi/dibaca'),
      headers: _headers(json: true),
    );

    if (response.statusCode == 200) {
      return true;
    }

    throw Exception(
      _errorMessage(
        _decodeMap(response.body),
        'Gagal menandai notifikasi petugas.',
      ),
    );
  }

  static Future<bool> tandaiSemuaNotifikasiPetugasDibaca() async {
    final response = await http.put(
      Uri.parse('$baseUrl/petugas/notifikasi/dibaca-semua'),
      headers: _headers(json: true),
    );

    if (response.statusCode == 200) {
      return true;
    }

    throw Exception(
      _errorMessage(
        _decodeMap(response.body),
        'Gagal memperbarui semua notifikasi petugas.',
      ),
    );
  }

  // ==========================================================
  // GET PROFIL PETUGAS
  // ==========================================================

  static Future<Map<String, dynamic>> getProfilPetugas() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/petugas/profil'),
        headers: {
          'Accept': 'application/json',
          if (_authToken != null) 'Authorization': 'Bearer $_authToken',
        },
      );

      final data = _decodeMap(response.body);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': data['data'],
          'message': data['message'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Gagal mengambil profil.',
      };
    } catch (e) {
      print('GET PROFIL PETUGAS ERROR: $e');

      return {'success': false, 'message': 'Tidak dapat terhubung ke server.'};
    }
  }

  // ==========================================================
  // UPDATE PROFIL PETUGAS
  // ==========================================================

  static Future<Map<String, dynamic>> updateProfilPetugas({
    required String namaLengkap,
    required String noTelepon,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/petugas/profil'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          if (_authToken != null) 'Authorization': 'Bearer $_authToken',
        },
        body: jsonEncode({
          'nama_lengkap': namaLengkap,
          'no_telepon': noTelepon,
        }),
      );

      final data = _decodeMap(response.body);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': data['data'],
          'message': data['message'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Gagal memperbarui profil.',
      };
    } catch (e) {
      print('UPDATE PROFIL PETUGAS ERROR: $e');

      return {'success': false, 'message': 'Tidak dapat terhubung ke server.'};
    }
  }

  // ==========================================================
  // UPDATE EMAIL PETUGAS
  // ==========================================================

  static Future<Map<String, dynamic>> updatePetugasEmail({
    required String email,
    required String currentPassword,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/petugas/email'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          if (_authToken != null) 'Authorization': 'Bearer $_authToken',
        },
        body: jsonEncode({'email': email, 'current_password': currentPassword}),
      );

      final data = _decodeMap(response.body);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'],
          'data': data['data'],
          'user': data['user'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Gagal memperbarui email.',
      };
    } catch (e) {
      print('UPDATE EMAIL PETUGAS ERROR: $e');

      return {'success': false, 'message': 'Tidak dapat terhubung ke server.'};
    }
  }

  // ==========================================================
  // UPDATE PASSWORD PETUGAS
  // ==========================================================

  static Future<Map<String, dynamic>> updatePetugasPassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/petugas/password'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          if (_authToken != null) 'Authorization': 'Bearer $_authToken',
        },
        body: jsonEncode({
          'current_password': currentPassword,
          'new_password': newPassword,
          'new_password_confirmation': newPasswordConfirmation,
        }),
      );

      final data = _decodeMap(response.body);

      if (response.statusCode == 200) {
        return {'success': true, 'message': data['message']};
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Gagal memperbarui password.',
      };
    } catch (e) {
      print('UPDATE PASSWORD PETUGAS ERROR: $e');

      return {'success': false, 'message': 'Tidak dapat terhubung ke server.'};
    }
  }

  // ==========================================================
  // DATA LAPORAN SETORAN ADMIN
  // ==========================================================

  static Future<List<SetoranModel>> getSetoran({int? bulan, int? tahun}) async {
    final uri = Uri.parse('$baseUrl/admin/laporan/setoran').replace(
      queryParameters: {
        if (bulan != null) 'bulan': '$bulan',
        if (tahun != null) 'tahun': '$tahun',
      },
    );

    print('TOKEN TERSEDIA: ${_authToken != null && _authToken!.isNotEmpty}');
    print('PANJANG TOKEN: ${_authToken?.length ?? 0}');

    final response = await http.get(uri, headers: _headers());

    print('LAPORAN STATUS: ${response.statusCode}');
    print('LAPORAN RESPONSE: ${response.body}');

    final decoded = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        decoded is Map
            ? decoded['message'] ?? 'Gagal mengambil laporan setoran'
            : 'Gagal mengambil laporan setoran',
      );
    }

    final dynamic items = decoded is List
        ? decoded
        : decoded is Map
        ? decoded['data']
        : null;

    if (items is! List) {
      throw Exception('Format respons data laporan tidak sesuai.');
    }

    return items
        .map(
          (item) => SetoranModel.fromJson(
            Map<String, dynamic>.from(item),
            beratDalamKg: true,
          ),
        )
        .toList();
  }

  static Future<PetugasPage<SetoranModel>> getPetugasSetoranPage({
    int? bulan,
    int? tahun,
    String? idNasabah,
    int page = 1,
    int perPage = 20,
  }) async {
    final uri = Uri.parse('$baseUrl/petugas/setoran').replace(
      queryParameters: {
        if (bulan != null) 'bulan': '$bulan',
        if (tahun != null) 'tahun': '$tahun',
        if (idNasabah != null) 'id_nasabah': '$idNasabah',
        'page': '$page',
        'per_page': '$perPage',
      },
    );

    final response = await http.get(uri, headers: _headers());

    return _parsePetugasPage<SetoranModel>(
      response,
      endpoint: 'setoran',
      mapItem: (item) => SetoranModel.fromJson(item),
    );
  }

  static Future<Map<String, dynamic>> tambahSetoran({
    required String idNasabah,
    required List<Map<String, dynamic>> items,
  }) async {
    // Laravel resolves the Petugas from the authenticated Sanctum user.
    final body = {
      'id_pengguna_nasabah': idNasabah,
      'items': items.map((item) {
        return {
          'id_jenis_sampah': item['id_jenis_sampah'],
          'berat_gram': item['berat_gram'],
        };
      }).toList(),
    };

    final response = await http.post(
      Uri.parse('$baseUrl/petugas/setoran'),
      headers: _headers(json: true),
      body: jsonEncode(body),
    );

    final data = _decodeMap(response.body);

    if (response.statusCode == 201) {
      return {
        'success': true,
        'message': data['message'] ?? 'Setoran berhasil disimpan',
        'data': data['data'],
      };
    }

    throw Exception(_errorMessage(data, 'Gagal menyimpan setoran'));
  }

  // ==========================================================
  // RIWAYAT TRANSAKSI ADMIN DAN SUPERADMIN
  // ==========================================================

  static Future<Map<String, dynamic>> getAdminRiwayatTransaksi({
    String? tanggalMulai,
    String? tanggalAkhir,
    String? namaNasabah,
    String? namaPetugas,
    String? jenisTransaksi,
    int page = 1,
    int perPage = 10,
  }) async {
    final uri = Uri.parse('$baseUrl/admin/transaksi/history').replace(
      queryParameters: {
        if (tanggalMulai != null && tanggalMulai.isNotEmpty)
          'tanggal_mulai': tanggalMulai,
        if (tanggalAkhir != null && tanggalAkhir.isNotEmpty)
          'tanggal_akhir': tanggalAkhir,
        if (namaNasabah != null && namaNasabah.trim().isNotEmpty)
          'nama_nasabah': namaNasabah.trim(),
        if (namaPetugas != null && namaPetugas.trim().isNotEmpty)
          'nama_petugas': namaPetugas.trim(),
        if (jenisTransaksi != null &&
            jenisTransaksi.isNotEmpty &&
            jenisTransaksi != 'Semua')
          'jenis_transaksi': jenisTransaksi,
        'page': '$page',
        'per_page': '$perPage',
      },
    );

    final response = await http.get(
      uri,
      headers: {
        ..._headers(),
        'Cache-Control': 'no-cache',
        'Pragma': 'no-cache',
      },
    );

    final data = _decodeMap(response.body);

    debugPrint('RIWAYAT ADMIN URL: $uri');
    debugPrint('RIWAYAT ADMIN STATUS: ${response.statusCode}');

    if (response.statusCode == 200) {
      return data;
    }

    throw Exception(_errorMessage(data, 'Gagal mengambil riwayat transaksi.'));
  }

  // ==========================================================
  // DOWNLOAD EXCEL REKAP SETORAN ADMIN
  // ==========================================================

  static Future<String> downloadExcelRekapSetoran({
    String? tanggalMulai,
    String? tanggalAkhir,
    String? namaNasabah,
    String? namaPetugas,
    String? jenisTransaksi,
  }) async {
    final uri = Uri.parse('$baseUrl/admin/transaksi/history/export').replace(
      queryParameters: {
        if (tanggalMulai != null && tanggalMulai.isNotEmpty)
          'tanggal_mulai': tanggalMulai,
        if (tanggalAkhir != null && tanggalAkhir.isNotEmpty)
          'tanggal_akhir': tanggalAkhir,
        if (namaNasabah != null && namaNasabah.trim().isNotEmpty)
          'nama_nasabah': namaNasabah.trim(),
        if (namaPetugas != null && namaPetugas.trim().isNotEmpty)
          'nama_petugas': namaPetugas.trim(),
        if (jenisTransaksi != null &&
            jenisTransaksi.isNotEmpty &&
            jenisTransaksi != 'Semua')
          'jenis_transaksi': jenisTransaksi,
      },
    );

    debugPrint('EXPORT EXCEL URL: $uri');

    final response = await http.get(
      uri,
      headers: {
        ..._headers(),
        'Accept':
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      },
    );

    if (response.statusCode != 200) {
      String pesan = 'Gagal mengunduh laporan setoran.';

      try {
        final data = _decodeMap(utf8.decode(response.bodyBytes));
        pesan = _errorMessage(data, pesan);
      } catch (_) {
        pesan = 'Gagal mengunduh Excel. HTTP ${response.statusCode}';
      }

      throw Exception(pesan);
    }

    if (response.bodyBytes.isEmpty) {
      throw Exception('File Excel yang diterima kosong.');
    }

    final fileName =
        'Rekap_Transaksi_SIRAYA_${DateTime.now().millisecondsSinceEpoch}.xlsx';

    final directory = await getTemporaryDirectory();
    final tempFile = File('${directory.path}/$fileName');

    await tempFile.writeAsBytes(response.bodyBytes, flush: true);

    final savedPath = await FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(
        sourceFilePath: tempFile.path,
        fileName: fileName,
      ),
    );

    if (savedPath == null || savedPath.isEmpty) {
      throw Exception('Penyimpanan file dibatalkan.');
    }

    return savedPath;
  }


  // ==========================================================
  // LAPORAN PENYERAHAN KE BANK SAMPAH INDUK
  // ==========================================================

  static String _laporanIndukUrl([String? idLaporan]) {
    final path = '$baseUrl/laporan-penyerahan-induk';

    if (idLaporan == null) return path;

    return '$path/$idLaporan';
  }

  // DOWNLOAD EXCEL LAPORAN PENYERAHAN
  static Future<String> downloadExcelLaporanPenyerahan(String idLaporan) async {
    final response = await http.get(
      Uri.parse('${_laporanIndukUrl(idLaporan)}/export-excel'),
      headers: {
        ..._headers(),
        'Accept':
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      },
    );

    if (response.statusCode != 200) {
      String pesan = 'Gagal mengunduh Excel laporan.';

      try {
        final data = _decodeMap(utf8.decode(response.bodyBytes));
        pesan = _errorMessage(data, pesan);
      } catch (_) {
        pesan = 'Gagal mengunduh Excel. HTTP ${response.statusCode}';
      }

      throw Exception(pesan);
    }

    if (response.bodyBytes.isEmpty) {
      throw Exception('File Excel yang diterima kosong.');
    }

    final fileName = 'laporan-penyerahan-bsi-$idLaporan.xlsx';

    final directory = await getTemporaryDirectory();
    final tempFile = File('${directory.path}/$fileName');

    await tempFile.writeAsBytes(response.bodyBytes, flush: true);

    final savedPath = await FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(
        sourceFilePath: tempFile.path,
        fileName: fileName,
      ),
    );

    if (savedPath == null || savedPath.isEmpty) {
      throw Exception('Penyimpanan Excel dibatalkan.');
    }

    return savedPath;
  }

  // DOWNLOAD PDF LAPORAN PENYERAHAN
  static Future<String> downloadPdfLaporanPenyerahan(String idLaporan) async {
    final response = await http.get(
      Uri.parse('${_laporanIndukUrl(idLaporan)}/export-pdf'),
      headers: {..._headers(), 'Accept': 'application/pdf'},
    );

    if (response.statusCode != 200) {
      String pesan = 'Gagal mengunduh PDF laporan.';

      try {
        final data = _decodeMap(utf8.decode(response.bodyBytes));
        pesan = _errorMessage(data, pesan);
      } catch (_) {
        pesan = 'Gagal mengunduh PDF. HTTP ${response.statusCode}';
      }

      throw Exception(pesan);
    }

    if (response.bodyBytes.isEmpty) {
      throw Exception('File PDF yang diterima kosong.');
    }

    final fileName = 'laporan-penyerahan-bsi-$idLaporan.pdf';

    final directory = await getTemporaryDirectory();
    final tempFile = File('${directory.path}/$fileName');

    await tempFile.writeAsBytes(response.bodyBytes, flush: true);

    final savedPath = await FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(
        sourceFilePath: tempFile.path,
        fileName: fileName,
      ),
    );

    if (savedPath == null || savedPath.isEmpty) {
      throw Exception('Penyimpanan PDF dibatalkan.');
    }

    return savedPath;
  }

  // AMBIL DAFTAR LAPORAN PENYERAHAN
  static Future<Map<String, dynamic>> getLaporanPenyerahanInduk({
    int page = 1,
  }) async {
    final response = await http.get(
      Uri.parse('${_laporanIndukUrl()}?page=$page'),
      headers: _headers(),
    );

    final data = _decodeMap(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        _errorMessage(data, 'Gagal mengambil daftar laporan penyerahan'),
      );
    }

    final dynamic items = data['data'];

    if (items is! List) {
      throw Exception('Format daftar laporan penyerahan tidak sesuai.');
    }

    final laporan = items
        .whereType<Map>()
        .map(
          (item) => LaporanPenyerahanIndukModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();

    return {
      'data': laporan,
      'current_page': data['current_page'] ?? 1,
      'last_page': data['last_page'] ?? 1,
      'per_page': data['per_page'] ?? 10,
      'total': data['total'] ?? laporan.length,
      'summary': data['summary'] ?? {},
    };
  }

  // AMBIL DATA UNTUK FORM BUAT LAPORAN
  static Future<List<Map<String, dynamic>>>
  getDataBuatLaporanPenyerahan() async {
    final response = await http.get(
      Uri.parse('${_laporanIndukUrl()}/data-buat'),
      headers: _headers(),
    );

    final data = _decodeMap(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        _errorMessage(data, 'Gagal mengambil data untuk laporan penyerahan'),
      );
    }

    final dynamic items = data['data'];

    if (items is! List) {
      throw Exception('Format data pembuatan laporan tidak sesuai.');
    }

    return items
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  // SIMPAN DRAFT LAPORAN PENYERAHAN
  static Future<Map<String, dynamic>> simpanDraftLaporanPenyerahan({
    required String tanggalLaporan,
    required List<Map<String, dynamic>> items,
  }) async {
    debugPrint('TANGGAL DIKIRIM: $tanggalLaporan');
    debugPrint(
      'BODY LAPORAN: ${jsonEncode({'tanggal_laporan': tanggalLaporan, 'items': items})}',
    );
    final response = await http.post(
      Uri.parse(_laporanIndukUrl()),
      headers: _headers(json: true),
      body: jsonEncode({'tanggal_laporan': tanggalLaporan, 'items': items}),
    );

    final data = _decodeMap(response.body);

    if (response.statusCode == 201) {
      return data;
    }

    throw Exception(
      _errorMessage(data, 'Gagal menyimpan draft laporan penyerahan'),
    );
  }

  // AMBIL DETAIL LAPORAN PENYERAHAN
  static Future<LaporanPenyerahanIndukModel> getDetailLaporanPenyerahan(
    String idLaporan,
  ) async {
    final response = await http.get(
      Uri.parse(_laporanIndukUrl(idLaporan)),
      headers: _headers(),
    );

    final data = _decodeMap(response.body);

    if (response.statusCode != 200) {
      throw Exception(_errorMessage(data, 'Gagal mengambil detail laporan'));
    }

    final dynamic item = data['data'];

    if (item is! Map) {
      throw Exception('Format detail laporan tidak sesuai.');
    }

    return LaporanPenyerahanIndukModel.fromJson(
      Map<String, dynamic>.from(item),
    );
  }

  // PERBARUI DRAFT LAPORAN PENYERAHAN
  static Future<Map<String, dynamic>> updateDraftLaporanPenyerahan({
    required String idLaporan,
    required String tanggalLaporan,
    required List<Map<String, dynamic>> items,
  }) async {
    final response = await http.put(
      Uri.parse(_laporanIndukUrl(idLaporan)),
      headers: _headers(json: true),
      body: jsonEncode({'tanggal_laporan': tanggalLaporan, 'items': items}),
    );

    final data = _decodeMap(response.body);

    if (response.statusCode == 200) {
      return data;
    }

    throw Exception(
      _errorMessage(data, 'Gagal memperbarui draft laporan penyerahan'),
    );
  }

  // HAPUS DRAFT LAPORAN PENYERAHAN
  static Future<bool> hapusDraftLaporanPenyerahan(String idLaporan) async {
    final response = await http.delete(
      Uri.parse(_laporanIndukUrl(idLaporan)),
      headers: _headers(),
    );

    final data = _decodeMap(response.body);

    if (response.statusCode == 200) {
      return true;
    }

    throw Exception(
      _errorMessage(data, 'Gagal menghapus draft laporan penyerahan'),
    );
  }

  // UBAH STATUS LAPORAN PENYERAHAN
  static Future<Map<String, dynamic>> ubahStatusLaporanPenyerahan({
    required String id,
    required String status,
  }) async {
    final response = await http.patch(
      Uri.parse('${_laporanIndukUrl(id)}/status'),
      headers: _headers(json: true),
      body: jsonEncode({'status': status}),
    );

    final data = _decodeMap(response.body);

    if (response.statusCode == 200) {
      return data;
    }

    throw Exception(
      _errorMessage(data, 'Gagal mengubah status laporan penyerahan'),
    );
  }

  // ==========================================================
  // DATA NASABAH PETUGAS
  // ==========================================================

  static Future<List<Map<String, dynamic>>> getNasabah() async {
    final response = await http.get(
      Uri.parse('$baseUrl/petugas/nasabah'),
      headers: {..._headers(), 'Cache-Control': 'no-cache'},
    );

    final decoded = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        decoded is Map
            ? decoded['message'] ?? 'Gagal mengambil data nasabah'
            : 'Gagal mengambil data nasabah',
      );
    }

    final dynamic items = decoded is List
        ? decoded
        : decoded is Map
        ? decoded['data']
        : null;

    if (items is! List) {
      throw Exception('Format respons data nasabah tidak sesuai.');
    }

    return items
        .map<Map<String, dynamic>>(
          (item) => Map<String, dynamic>.from(item as Map),
        )
        .toList();
  }

  static Future<PetugasPage<Map<String, dynamic>>> getPetugasNasabahPage({
    String keyword = '',
    int page = 1,
    int perPage = 20,
  }) async {
    final uri = Uri.parse('$baseUrl/petugas/nasabah').replace(
      queryParameters: {
        if (keyword.trim().isNotEmpty) 'keyword': keyword.trim(),
        'page': '$page',
        'per_page': '$perPage',
      },
    );

    final response = await http.get(
      uri,
      headers: {..._headers(), 'Cache-Control': 'no-cache'},
    );

    return _parsePetugasPage<Map<String, dynamic>>(
      response,
      endpoint: 'nasabah',
      mapItem: (item) => item,
    );
  }

  static Future<Map<String, dynamic>> getPetugasNasabahDetail(String id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/petugas/nasabah/$id'),
      headers: _headers(),
    );

    final decoded = _decodeMap(response.body);

    if (response.statusCode != 200 || decoded['data'] is! Map) {
      throw Exception(decoded['message'] ?? 'Gagal mengambil detail nasabah');
    }

    return Map<String, dynamic>.from(decoded['data']);
  }

  // ==========================================================
  // PENARIKAN NASABAH
  // ==========================================================

  // AJUKAN PENARIKAN
  static Future<Map<String, dynamic>> ajukanPenarikan({
    required double nominal,
  }) async {
    try {
      if (_authToken == null || _authToken!.isEmpty) {
        throw Exception('Sesi login berakhir. Silakan login kembali.');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/nasabah/penarikan'),
        headers: _headers(json: true),
        body: jsonEncode({'nominal': nominal}),
      );

      print('AJUKAN PENARIKAN STATUS: ${response.statusCode}');
      print('AJUKAN PENARIKAN RESPONSE: ${response.body}');

      final data = _decodeMap(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': true,
          'message': data['message'] ?? 'Pengajuan penarikan berhasil dibuat.',
          'data': data['data'],
        };
      }

      return {
        'success': false,
        'message': _errorMessage(data, 'Gagal mengajukan penarikan'),
      };
    } catch (e) {
      print('AJUKAN PENARIKAN ERROR: $e');
      rethrow;
    }
  }

  // RIWAYAT PENARIKAN NASABAH
  static Future<Map<String, dynamic>> getRiwayatPenarikanNasabah(
    String idNasabah, {
    int page = 1,
  }) async {
    final uri = Uri.parse(
      '$baseUrl/nasabah/$idNasabah/penarikan',
    ).replace(
      queryParameters: {
        'page': '$page',
      },
    );

    final response = await http.get(
      uri,
      headers: {
        ..._headers(),
        'Cache-Control': 'no-cache',
      },
    );

    final decoded = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        decoded is Map
            ? decoded['message'] ?? 'Gagal mengambil riwayat penarikan'
            : 'Gagal mengambil riwayat penarikan',
      );
    }

    if (decoded is! Map || decoded['data'] is! List) {
      throw Exception('Format respons riwayat penarikan tidak sesuai.');
    }

    return {
      'data': List<Map<String, dynamic>>.from(
        (decoded['data'] as List).map(
          (item) => Map<String, dynamic>.from(item as Map),
        ),
      ),
      'saldo_tertahan': decoded['saldo_tertahan'] ?? 0,
      'meta': Map<String, dynamic>.from(decoded['meta'] as Map),
    };
  }

  // BATALKAN PENARIKAN NASABAH
  static Future<bool> batalkanPenarikanNasabah({
    required String idNasabah,
    required String idPenarikan,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/nasabah/$idNasabah/penarikan/$idPenarikan/batalkan'),
      headers: _headers(json: true),
    );

    print('BATALKAN PENARIKAN STATUS: ${response.statusCode}');
    print('BATALKAN PENARIKAN RESPONSE: ${response.body}');

    final data = _decodeMap(response.body);

    if (response.statusCode == 200) {
      return true;
    }

    throw Exception(_errorMessage(data, 'Gagal membatalkan penarikan'));
  }

  // EDIT PENARIKAN NASABAH
  static Future<Map<String, dynamic>> updatePenarikanNasabah({
    required String idNasabah,
    required String idPenarikan,
    required double nominal,
  }) async {
    if (_authToken == null || _authToken!.isEmpty) {
      throw Exception('Sesi login berakhir. Silahkan login kembali');
    }

    final response = await http.put(
      Uri.parse('$baseUrl/nasabah/$idNasabah/penarikan/$idPenarikan'),
      headers: _headers(json: true),
      body: jsonEncode({'nominal': nominal}),
    );

    print('EDIT PENARIKAN STATUS: ${response.statusCode}');
    print('EDIT PENARIKAN RESPONSE: ${response.body}');

    final data = _decodeMap(response.body);

    if (response.statusCode == 200) {
      return {
        'success': true,
        'message':
            data['message'] ?? 'Pengajuan penarikan berhasil diperbarui.',
        'data': data['data'],
      };
    }

    return {
      'success': false,
      'message': _errorMessage(data, 'Gagal mengubah nominal penarikan'),
    };
  }

  // ==========================================================
  // RIWAYAT SETORAN NASABAH
  // ==========================================================

  static Future<List<SetoranModel>> getRiwayatSetoranNasabah(
    String idNasabah,
  ) async {
    final items = await _getAllPaginatedItems(
      'nasabah/$idNasabah/setoran',
      label: 'riwayat setoran',
    );

    return items.map(SetoranModel.fromJson).toList();
  }

  // ==========================================================
  // PENARIKAN PETUGAS
  // ==========================================================

  static Future<List<Map<String, dynamic>>> getPenarikanPetugas({
    int? bulan,
    int? tahun,
  }) async {
    final uri = Uri.parse('$baseUrl/petugas/penarikan').replace(
      queryParameters: {
        if (bulan != null) 'bulan': '$bulan',
        if (tahun != null) 'tahun': '$tahun',
      },
    );

    final response = await http.get(uri, headers: _headers());

    print('GET PENARIKAN STATUS: ${response.statusCode}');
    print('GET PENARIKAN RESPONSE: ${response.body}');

    final decoded = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        decoded is Map
            ? decoded['message'] ?? 'Gagal mengambil daftar penarikan'
            : 'Gagal mengambil daftar penarikan',
      );
    }

    final dynamic items = decoded is List
        ? decoded
        : decoded is Map
        ? decoded['data']
        : null;

    if (items is! List) {
      throw Exception('Format daftar penarikan tidak sesuai.');
    }

    return items
        .map<Map<String, dynamic>>(
          (item) => Map<String, dynamic>.from(item as Map),
        )
        .toList();
  }

  static Future<PetugasPage<Map<String, dynamic>>> getPetugasPenarikanPage({
    int? bulan,
    int? tahun,
    String? status,
    String? dariTanggal,
    String? sampaiTanggal,
    int page = 1,
    int perPage = 20,
  }) async {
    final uri = Uri.parse('$baseUrl/petugas/penarikan').replace(
      queryParameters: {
        if (bulan != null) 'bulan': '$bulan',
        if (tahun != null) 'tahun': '$tahun',
        if (status != null && status != 'Semua') 'status': status,
        if (dariTanggal != null) 'tanggal_mulai': dariTanggal,
        if (sampaiTanggal != null) 'tanggal_akhir': sampaiTanggal,
        'page': '$page',
        'per_page': '$perPage',
      },
    );

    final response = await http.get(uri, headers: _headers());

    print('URL FILTER PENARIKAN: $uri');

    return _parsePetugasPage<Map<String, dynamic>>(
      response,
      endpoint: 'penarikan',
      mapItem: (item) => item,
    );
  }

  // CARI PENARIKAN DENGAN KODE VERIFIKASI
  static Future<Map<String, dynamic>> cariPenarikanPetugas(
    String kodeVerifikasi,
  ) async {
    final uri = Uri.parse('$baseUrl/petugas/penarikan/cari').replace(
      queryParameters: {'kode_verifikasi': kodeVerifikasi.trim().toUpperCase()},
    );

    final response = await http.get(uri, headers: _headers());

    print('CARI PENARIKAN STATUS: ${response.statusCode}');
    print('CARI PENARIKAN RESPONSE: ${response.body}');

    final data = _decodeMap(response.body);

    if (response.statusCode == 200) {
      final detail = data['data'];

      if (detail is! Map) {
        throw Exception('Detail pengajuan tidak ditemukan.');
      }

      return Map<String, dynamic>.from(detail);
    }

    throw Exception(data['message'] ?? 'Pengajuan penarikan tidak ditemukan.');
  }

  // PROSES PENARIKAN PETUGAS
  static Future<Map<String, dynamic>> prosesPenarikanPetugas({
    required String idPenarikan,
    required String status,
    required String kodeVerifikasi,
  }) async {
    // Laravel resolves the Petugas from the authenticated Sanctum user.
    final statusApi = switch (status) {
      'Disetujui' => 'approved',
      'Ditolak' => 'rejected',
      _ => throw ArgumentError('Status penarikan tidak valid.'),
    };

    final body = <String, dynamic>{
      'status': statusApi,
      if (statusApi == 'approved')
        'kode_verifikasi': kodeVerifikasi.trim(),
    };

    final response = await http.put(
      Uri.parse('$baseUrl/petugas/penarikan/$idPenarikan/proses'),
      headers: _headers(json: true),
      body: jsonEncode(body),
    );

    print('PROSES PENARIKAN STATUS: ${response.statusCode}');
    print('PROSES PENARIKAN RESPONSE: ${response.body}');

    final data = _decodeMap(response.body);

    if (response.statusCode == 200) {
      return {
        'success': true,
        'message': data['message'] ?? 'Penarikan berhasil diproses.',
        'data': data['data'],
      };
    }

    throw Exception(_errorMessage(data, 'Gagal memproses penarikan.'));
  }
  // ==========================================================
  // HELPER PAGINATION PETUGAS
  // ==========================================================

  static PetugasPage<T> _parsePetugasPage<T>(
    http.Response response, {
    required String endpoint,
    required T Function(Map<String, dynamic>) mapItem,
  }) {
    final decoded = jsonDecode(response.body);

    if (response.statusCode != 200 || decoded is! Map) {
      throw Exception(
        decoded is Map
            ? decoded['message'] ?? 'Gagal mengambil data $endpoint'
            : 'Gagal mengambil data $endpoint',
      );
    }

    final data = decoded['data'];

    if (data is! List) {
      throw Exception('Format response pagination $endpoint tidak sesuai');
    }

    final meta = decoded['meta'] is Map
        ? Map<String, dynamic>.from(decoded['meta'])
        : <String, dynamic>{};

    int number(String key, int fallback) {
      return int.tryParse(meta[key]?.toString() ?? '') ?? fallback;
    }

    return PetugasPage<T>(
      items: data
          .map((item) => mapItem(Map<String, dynamic>.from(item as Map)))
          .toList(),
      currentPage: number('current_page', 1),
      lastPage: number('last_page', 1),
      total: number('total', data.length),
    );
  }

  static Future<List<Map<String, dynamic>>> _getAllPaginatedItems(
    String endpoint, {
    required String label,
  }) async {
    final items = <Map<String, dynamic>>[];
    var page = 1;

    while (true) {
      final uri = Uri.parse('$baseUrl/$endpoint').replace(
        queryParameters: {'page': '$page', 'per_page': '20'},
      );
      final response = await http.get(
        uri,
        headers: {..._headers(), 'Cache-Control': 'no-cache'},
      );
      final decoded = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw Exception(
          decoded is Map
              ? decoded['message'] ?? 'Gagal mengambil $label'
              : 'Gagal mengambil $label',
        );
      }

      final dynamic data = decoded is List
          ? decoded
          : decoded is Map
          ? decoded['data']
          : null;

      if (data is! List) {
        throw Exception('Format respons $label tidak sesuai.');
      }

      items.addAll(
        data.map((item) => Map<String, dynamic>.from(item as Map)),
      );

      if (decoded is! Map || decoded['meta'] is! Map || data.isEmpty) {
        break;
      }

      final meta = Map<String, dynamic>.from(decoded['meta'] as Map);
      final lastPage =
          int.tryParse(meta['last_page']?.toString() ?? '') ?? page;

      if (page >= lastPage) break;
      page++;
    }

    return items;
  }

  // ==========================================================
  // PROFIL NASABAH
  // ==========================================================

  static Future<Map<String, dynamic>> getProfilNasabah(String idNasabah) async {
    final response = await http.get(
      Uri.parse('$baseUrl/nasabah/$idNasabah/profil'),
      headers: {..._headers(), 'Cache-Control': 'no-cache'},
    );

    print('========== PROFIL NASABAH ==========');
    print('ID NASABAH: $idNasabah');
    print('TOKEN TERSEDIA: ${_authToken != null && _authToken!.isNotEmpty}');
    print('PROFIL STATUS: ${response.statusCode}');
    print('PROFIL RESPONSE: ${response.body}');
    print('====================================');

    final decoded = _decodeMap(response.body);

    if (response.statusCode == 200 && decoded['data'] is Map) {
      return Map<String, dynamic>.from(decoded['data']);
    }

    throw Exception(decoded['message'] ?? 'Gagal mengambil profil nasabah.');
  }

  // UPLOAD FOTO PROFIL NASABAH
  static Future<Map<String, dynamic>> uploadFotoProfilNasabah({
    required String idNasabah,
    required File foto,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/nasabah/$idNasabah/foto-profil'),
    );

    request.headers.addAll(_headers());

    final namaFile = foto.path.split('/').last.toLowerCase();

    String? mimeSubtype;

    if (namaFile.endsWith('.jpg') || namaFile.endsWith('.jpeg')) {
      mimeSubtype = 'jpeg';
    } else if (namaFile.endsWith('.png')) {
      mimeSubtype = 'png';
    } else if (namaFile.endsWith('.webp')) {
      mimeSubtype = 'webp';
    }

    if (mimeSubtype == null) {
      throw Exception('Format foto harus JPG, JPEG, PNG, atau WEBP');
    }

    request.files.add(
      await http.MultipartFile.fromPath(
        'foto_profil',
        foto.path,
        contentType: MediaType('image', mimeSubtype),
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    print('UPLOAD FOTO STATUS: ${response.statusCode}');
    print('UPLOAD FOTO RESPONSE: ${response.body}');

    final decoded = _decodeMap(response.body);

    if (response.statusCode == 200 && decoded['data'] is Map) {
      return Map<String, dynamic>.from(decoded['data']);
    }

    throw Exception(decoded['message'] ?? 'Gagal mengunggah foto profil.');
  }

  // HAPUS FOTO PROFIL NASABAH
  static Future<bool> hapusFotoProfilNasabah({required String idNasabah}) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/nasabah/$idNasabah/foto-profil'),
      headers: _headers(),
    );

    if (response.statusCode == 200) return true;

    throw Exception(
      _errorMessage(_decodeMap(response.body), 'Gagal menghapus foto profil.'),
    );
  }

  // UPDATE PROFIL NASABAH
  static Future<bool> updateProfilNasabah({
    required String idNasabah,
    required String namaLengkap,
    required String email,
    required String noTelepon,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/nasabah/$idNasabah/profil'),
      headers: _headers(json: true),
      body: jsonEncode({
        'nama_lengkap': namaLengkap,
        'email': email,
        'no_telepon': noTelepon,
      }),
    );

    final decoded = _decodeMap(response.body);

    if (response.statusCode == 200) return true;

    throw Exception(_errorMessage(decoded, 'Gagal memperbarui profil.'));
  }

  // UBAH PASSWORD NASABAH
  static Future<bool> ubahPasswordNasabah({
    required String idNasabah,
    String? passwordLama,
    required String passwordBaru,
    required String konfirmasiPassword,
  }) async {
    final body = <String, String>{
      'password_baru': passwordBaru,
      'konfirmasi_password': konfirmasiPassword,
    };

    if (passwordLama != null) {
      body['password_lama'] = passwordLama;
    }

    final response = await http.put(
      Uri.parse('$baseUrl/nasabah/$idNasabah/password'),
      headers: _headers(json: true),
      body: jsonEncode(body),
    );

    final decoded = _decodeMap(response.body);

    if (response.statusCode == 200) return true;

    throw Exception(_errorMessage(decoded, 'Gagal mengubah password.'));
  }

  // ==========================================================
  // NOTIFIKASI NASABAH
  // ==========================================================

  static Future<Map<String, dynamic>> getNotifikasiNasabah(
    String idNasabah,
  ) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/nasabah/$idNasabah/notifikasi'
        '?t=${DateTime.now().millisecondsSinceEpoch}',
      ),
      headers: {..._headers(), 'Cache-Control': 'no-cache'},
    );

    final decoded = _decodeMap(response.body);

    if (response.statusCode == 200) return decoded;

    throw Exception(decoded['message'] ?? 'Gagal mengambil notifikasi.');
  }

  static Future<bool> tandaiNotifikasiDibaca({
    required String idNasabah,
    required String idNotifikasi,
  }) async {
    final response = await http.put(
      Uri.parse(
        '$baseUrl/nasabah/$idNasabah/notifikasi/'
        '$idNotifikasi/dibaca',
      ),
      headers: _headers(json: true),
    );

    if (response.statusCode == 200) return true;

    throw Exception(
      _errorMessage(_decodeMap(response.body), 'Gagal menandai notifikasi.'),
    );
  }

  static Future<bool> tandaiSemuaNotifikasiDibaca(String idNasabah) async {
    final response = await http.put(
      Uri.parse('$baseUrl/nasabah/$idNasabah/notifikasi/dibaca-semua'),
      headers: _headers(json: true),
    );

    if (response.statusCode == 200) return true;

    throw Exception(
      _errorMessage(_decodeMap(response.body), 'Gagal memperbarui notifikasi.'),
    );
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String noTelepon,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/register'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'name': name,
          'no_telepon': noTelepon,
          'email': email,
          'password': password,
          'password_confirmation': passwordConfirmation,
        }),
      );

      final data = _decodeMap(response.body);

      return {
        'success': response.statusCode == 201 &&
            data['success'] == true,
        'message': data['message'] ?? 'Registrasi gagal.',
      };
    } catch (e) {
      print('REGISTER ERROR: $e');

      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server.',
      };
    }
  }
}
