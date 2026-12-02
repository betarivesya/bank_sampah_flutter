import 'package:flutter/material.dart';
import 'package:bank_sampah_flutter/services/api_service.dart';

class AdminDrawer extends StatelessWidget {
  final String selectedMenu;
  final Function(String) onMenuSelected;
  final VoidCallback onLogout;
  final bool isSuperadmin;

  const AdminDrawer({
    super.key,
    required this.selectedMenu,
    required this.onMenuSelected,
    required this.onLogout,
    this.isSuperadmin = false,
  });

  static const Color darkGreen = Color(0xFF0F463D);
  static const Color primaryGreen = Color(0xFF2F806B);

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: darkGreen,
      child: SafeArea(
        child: Column(
          children: [
            // ==================================================
            // HEADER DRAWER
            // ==================================================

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
                      'assets/images/logo-griya-ayu.png',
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

            // ==================================================
            // DAFTAR MENU YANG BISA DI-SCROLL
            // ==================================================
            Expanded(
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 18),

                    // LABEL MENU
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
                    // MENU ADMIN
                    _drawerMenu(
                      context: context,
                      icon: Icons.home_rounded,
                      title: 'Dashboard',
                      menuKey: 'dashboard',
                    ),

                    _drawerMenu(
                      context: context,
                      icon: Icons.recycling_outlined,
                      title: 'Kelola Sampah',
                      menuKey: 'sampah',
                    ),

                    _drawerMenu(
                      context: context,
                      icon: Icons.people_outline_rounded,
                      title: 'Manajemen Pengguna',
                      menuKey: 'pengguna',
                    ),

                    _drawerMenu(
                      context: context,
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Manajemen Keuangan',
                      menuKey: 'keuangan',
                    ),

                    _drawerMenu(
                      context: context,
                      icon: Icons.receipt_long_outlined,
                      title: 'Riwayat Transaksi',
                      menuKey: 'riwayat-transaksi',
                    ),

                    _drawerMenu(
                      context: context,
                      icon: Icons.bar_chart_outlined,
                      title: 'Laporan',
                      menuKey: 'laporan',
                    ),

                    if (isSuperadmin)
                      _drawerMenu(
                        context: context,
                        icon: Icons.manage_accounts_outlined,
                        title: 'Pengaturan Akun',
                        menuKey: 'pengaturan-akun',
                      ),
                  ],
                ),
              ),
            ),

            // ==================================================
            // PROFILE ADMIN DAN LOGOUT
            // TETAP DI BAGIAN BAWAH DRAWER
            // ==================================================
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  // AVATAR
                  Container(
                    width: 45,
                    height: 45,
                    decoration: const BoxDecoration(
                      color: Color(0xFF4FD1A5),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Text(
                        'A',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 11),

                  // NAMA ADMIN
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Admin',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Administrator',
                          style: TextStyle(color: Colors.white60, fontSize: 10),
                        ),
                      ],
                    ),
                  ),

                  // LOGOUT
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

  // ==========================================================
  // ITEM MENU
  // ==========================================================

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
