import 'package:flutter/material.dart';

class PetugasDrawer extends StatelessWidget {
  static const Color darkGreen = Color(0xFF0F463D);
  static const Color primaryGreen = Color(0xFF2F806B);

  final String selectedMenu;
  final Function(String) onMenuSelected;
  final VoidCallback onLogout;
  final VoidCallback onProfileTap;

  /// Nama lengkap petugas yang diambil dari data profil/login.
  /// Contoh: "Farez Ramadhan" akan ditampilkan sebagai "Farez".
  final String namaPetugas;

  const PetugasDrawer({
    super.key,
    required this.selectedMenu,
    required this.onMenuSelected,
    required this.onLogout,
    required this.onProfileTap,
    this.namaPetugas = 'Petugas',
  });

  String get _namaDepan {
    final nama = namaPetugas.trim();
    if (nama.isEmpty) return 'Petugas';
    return nama.split(RegExp(r'\s+')).first;
  }

  String get _inisialNama =>
      _namaDepan.isEmpty ? 'P' : _namaDepan.substring(0, 1).toUpperCase();

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: darkGreen,
      child: SafeArea(
        child: Column(
          children: [
            // HEADER DRAWER
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: primaryGreen,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.12),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'assets/images/logo-griya-ayu-sidebar.png',
                      width: 46,
                      height: 46,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 13),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SIRAYA',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Bank Sampah',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          'Griya Ayu',
                          style: TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Container(height: 1, color: Colors.white24),

            // DAFTAR MENU
            Expanded(
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 18),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'MENU',
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    _drawerMenu(
                      context: context,
                      icon: Icons.home_rounded,
                      title: 'Dashboard',
                      menuKey: 'dashboard',
                    ),
                    _drawerMenu(
                      context: context,
                      icon: Icons.recycling_outlined,
                      title: 'Setor Sampah',
                      menuKey: 'setoran',
                    ),
                    _drawerMenu(
                      context: context,
                      icon: Icons.receipt_long_outlined,
                      title: 'Riwayat Transaksi',
                      menuKey: 'riwayat',
                    ),
                    _drawerMenu(
                      context: context,
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Penarikan Saldo',
                      menuKey: 'penarikan',
                    ),
                  ],
                ),
              ),
            ),

            // PROFIL PETUGAS DAN LOGOUT
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.09),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  // Area foto/inisial dan nama dapat ditekan untuk membuka profil.
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.pop(context);
                        onProfileTap();
                      },
                      child: Row(
                        children: [
                          Container(
                            width: 45,
                            height: 45,
                            decoration: const BoxDecoration(
                              color: Color(0xFF4FD1A5),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                _inisialNama,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _namaDepan,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                const Text(
                                  'Petugas Pelayanan',
                                  style: TextStyle(
                                    color: Colors.white60,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // TOMBOL LOGOUT
                  InkWell(
                    borderRadius: BorderRadius.circular(11),
                    onTap: () {
                      Navigator.pop(context);
                      onLogout();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.logout_rounded,
                        color: Color(0xFFB42318),
                        size: 21,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ITEM MENU
  Widget _drawerMenu({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String menuKey,
  }) {
    final bool active = selectedMenu == menuKey;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: active ? primaryGreen : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            Navigator.pop(context);
            onMenuSelected(menuKey);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: active ? Colors.white : Colors.white70,
                  size: 21,
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: active ? Colors.white : Colors.white70,
                      fontSize: 14,
                      fontWeight: active ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
