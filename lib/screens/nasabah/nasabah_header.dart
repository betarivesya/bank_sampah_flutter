import 'package:flutter/material.dart';

import '../../app_styles.dart';

class NasabahHeader extends StatelessWidget {
  final int jumlahNotifikasi;
  final VoidCallback onNotifikasiTap;
  final VoidCallback onLogoutTap;

  const NasabahHeader({
    super.key,
    required this.jumlahNotifikasi,
    required this.onNotifikasiTap,
    required this.onLogoutTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadiusGeometry.circular(12),
            child: Image.asset(
              'assets/images/logo-griya-ayu.png',
              width: 46,
              height: 46,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SIRAYA',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: NasabahThemeColors.text(context),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Bank Sampah Griya Ayu',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF2D765D),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          _buildHeaderButton(
            context: context,
            icon: Icons.notifications_none_rounded,
            onTap: onNotifikasiTap,
            notificationCount: jumlahNotifikasi,
          ),

          const SizedBox(width: 8),

          _buildHeaderButton(
            context: context,
            icon: Icons.logout_rounded,
            onTap: onLogoutTap,
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderButton({
    required BuildContext context,
    required IconData icon,
    required VoidCallback onTap,
    int notificationCount = 0,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: NasabahThemeColors.surface(context),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: NasabahThemeColors.border(context)),
              ),
              child: Icon(
                icon,
                color: NasabahThemeColors.text(context),
                size: 21,
              ),
            ),
          ),
        ),

        if (notificationCount > 0)
          Positioned(
            top: -5,
            right: -5,
            child: Container(
              constraints: const BoxConstraints(minWidth: 19, minHeight: 19),
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFD88916),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark ? const Color(0xFF1D2B27) : Colors.white,
                  width: 1.5,
                ),
              ),
              child: Text(
                notificationCount > 99 ? '99+' : notificationCount.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
