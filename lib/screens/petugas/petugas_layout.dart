import 'dart:async';

import 'package:bank_sampah_flutter/app_styles.dart';
import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../auth/login_screen.dart';

import 'petugas_profile_screen.dart';
import 'notifikasi_petugas.dart';
import 'petugas_dashboard.dart';
import 'petugas_drawer.dart';
import 'setoran_screen.dart';
import 'penarikan_screen.dart';
import 'riwayat_transaksi_screen.dart';


class PetugasLayout extends StatefulWidget {
  const PetugasLayout({super.key});

  @override
  State<PetugasLayout> createState() => _PetugasLayoutState();
}

class _PetugasLayoutState extends State<PetugasLayout> {
  static const Color darkGreen = Color(0xFF075B4F);
  static const Color background = Color(0xFFF6F8F7);
  static const Color textDark = Color(0xFF172033);

  String _selectedMenu = 'dashboard';
  String _namaPetugas = 'Petugas';

  int _jumlahNotifikasiBelumDibaca = 0;
  Timer? _timerNotifikasi;

  @override
  void initState() {
    super.initState();

    _muatNamaPetugas();
    _muatJumlahNotifikasi();

    _timerNotifikasi = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _muatJumlahNotifikasi(),
    );
  }

  @override
  void dispose() {
    _timerNotifikasi?.cancel();
    super.dispose();
  }

  // Mengambil nama lengkap dari endpoint profil petugas.
  Future<void> _muatNamaPetugas() async {
    try {
      final result = await ApiService.getProfilPetugas();
      if (!mounted) return;

      if (result['success'] == true && result['data'] is Map) {
        final data = Map<String, dynamic>.from(result['data']);
        final nama = data['nama_lengkap']?.toString().trim() ?? '';

        if (nama.isNotEmpty) {
          setState(() => _namaPetugas = nama);
        }
      }
    } catch (_) {
      // Jika data profil gagal dimuat, drawer tetap menampilkan "Petugas".
    }
  }

  void _selectMenu(String menu) {
    setState(() {
      _selectedMenu = menu;
    });
  }

    Future<void> _muatJumlahNotifikasi() async {
      try {
        final hasil = await ApiService.getNotifikasiPetugas();

        if (!mounted) return;

        final data = hasil['data'];

        if (data is List) {
          final jumlah = data.where((item) {
            if (item is! Map) return false;

            final dibaca = item['dibaca'];

            return dibaca != true &&
                dibaca.toString() != '1' &&
                dibaca.toString().toLowerCase() != 'true';
          }).length;

          setState(() {
            _jumlahNotifikasiBelumDibaca = jumlah;
          });
        }
      } catch (_) {
        // Pertahankan jumlah sebelumnya jika API gagal.
      }
    }

    Future<void> _bukaNotifikasi() async {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const NotifikasiPetugas(),
        ),
      );

      if (mounted) {
        _muatJumlahNotifikasi();
      }
    }

  // ==========================================================
  // LOGOUT
  // ==========================================================

  void _logout() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Keluar dari akun?',
            style: TextStyle(fontWeight: FontWeight.bold, color: textDark),
          ),
          content: const Text(
            'Apakah kamu yakin ingin keluar dari akun Petugas?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Batal',
                style: TextStyle(color: Color(0xFF71847F)),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
                ApiService.clearSession();
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              },
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );
  }

  // ==========================================================
  // KONFIRMASI KELUAR DENGAN TOMBOL BACK
  // ==========================================================

  void _showExitConfirmation() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Keluar dari aplikasi?',
            style: TextStyle(fontWeight: FontWeight.bold, color: textDark),
          ),
          content: const Text(
            'Apakah kamu yakin ingin keluar dari aplikasi Bank Sampah Griya Ayu?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'Batal',
                style: TextStyle(color: Color(0xFF71847F)),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB42318),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
                Navigator.pop(context, true);
              },
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );
  }

  // ==========================================================
  // BODY SESUAI MENU
  // ==========================================================

  Widget _buildBody() {
    switch (_selectedMenu) {
      case 'setoran':
        return const SetoranScreen();
      case 'riwayat':
        return const RiwayatTransaksiScreen();
      case 'penarikan':
        return const PenarikanScreen();
      case 'profil':
        return const PetugasProfileScreen();
      case 'dashboard':
      default:
        return PetugasDashboard(onMenuSelected: _selectMenu);
    }
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        if (_selectedMenu != 'dashboard') {
          setState(() => _selectedMenu = 'dashboard');
          return;
        }

        _showExitConfirmation();
      },
      child: Scaffold(
        backgroundColor: background,
        drawer: PetugasDrawer(
          selectedMenu: _selectedMenu,
          onMenuSelected: _selectMenu,
          onLogout: _logout,
          onProfileTap: () => _selectMenu('profil'),
          namaPetugas: _namaPetugas,
        ),
        appBar: AppBar(
          backgroundColor: darkGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          titleSpacing: 0,
          title: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFF2E8B72),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Image.asset(
                  'assets/images/logo-griya-ayu.png',
                  width: 46,
                  height: 46,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 10),
              const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'SIRAYA',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1.2,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Bank Sampah Griya Ayu',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white70,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Notifikasi',
              onPressed: _bukaNotifikasi,
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(
                    Icons.notifications_none_outlined,
                    size: 25,
                  ),
                  if (_jumlahNotifikasiBelumDibaca > 0)
                    Positioned(
                      right: -7,
                      top: -5,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 17,
                          minHeight: 17,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        decoration: const BoxDecoration(
                          color: Color(0xFFE53935),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _jumlahNotifikasiBelumDibaca > 99
                              ? '99+'
                              : '$_jumlahNotifikasiBelumDibaca',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        body: _buildBody(),
      ),
    );
  }
}
