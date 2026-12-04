import 'package:flutter/material.dart';

import '../../app_styles.dart';
import '../../services/api_service.dart';
import '../auth/lupa_password_screen.dart';
import 'nasabah_dashboard.dart';

class UbahPasswordScreen extends StatefulWidget {
  final String idNasabah;
  final bool hasPassword;

  const UbahPasswordScreen({
    super.key,
    required this.idNasabah,
    required this.hasPassword,
  });

  @override
  State<UbahPasswordScreen> createState() => _UbahPasswordScreenState();
}

class _UbahPasswordScreenState extends State<UbahPasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  final _passwordLamaController = TextEditingController();
  final _passwordBaruController = TextEditingController();
  final _konfirmasiController = TextEditingController();

  bool _sembunyikanLama = true;
  bool _sembunyikanBaru = true;
  bool _sembunyikanKonfirmasi = true;
  bool _sedangMenyimpan = false;

  @override
  void dispose() {
    _passwordLamaController.dispose();
    _passwordBaruController.dispose();
    _konfirmasiController.dispose();
    super.dispose();
  }

  Future<void> _simpanPassword() async {
    FocusScope.of(context).unfocus();

    if (_sedangMenyimpan) return;

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _sedangMenyimpan = true;
    });

    try {
      await ApiService.ubahPasswordNasabah(
        idNasabah: widget.idNasabah,
        passwordLama: widget.hasPassword ? _passwordLamaController.text : null,
        passwordBaru: _passwordBaruController.text,
        konfirmasiPassword: _konfirmasiController.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.hasPassword
                ? 'Password berhasil diubah.'
                : 'Password berhasil dibuat.',
          ),
          backgroundColor: Color(0xFF298357),
        ),
      );

      if (widget.hasPassword) {
        // Perubahan password biasa: kembali ke halaman sebelumnya.
        Navigator.pop(context, true);
      } else {
        // Pembuatan password pertama: langsung masuk dashboard.
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => NasabahDashboard(
              idNasabah: widget.idNasabah,
            ),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      if (!mounted) return;

      final pesan = e.toString().replaceFirst('Exception: ', '');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesan), backgroundColor: Color(0xFFB42318)),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sedangMenyimpan = false;
        });
      }
    }
  }

  Widget _buildPasswordField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool tersembunyi,
    required VoidCallback onToggle,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: NasabahThemeColors.text(context),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: tersembunyi,
          enabled: !_sedangMenyimpan,
          validator: validator,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 13),
            suffixIcon: IconButton(
              onPressed: _sedangMenyimpan ? null : onToggle,
              icon: Icon(
                tersembunyi
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
              ),
            ),
            filled: true,
            fillColor: NasabahThemeColors.surface(context),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: NasabahThemeColors.border(context)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: NasabahThemeColors.border(context)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
            errorMaxLines: 2,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NasabahThemeColors.background(context),
      appBar: AppBar(
        backgroundColor: NasabahThemeColors.background(context),
        foregroundColor: NasabahThemeColors.text(context),
        elevation: 0,
        title: Text(
          widget.hasPassword ? 'Ubah Password' : 'Buat Password',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.lock_outline,
                        color: AppColors.primary,
                        size: 24,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          widget.hasPassword
                              ? 'Gunakan password yang kuat dan jangan '
                                    'membagikannya kepada orang lain.'
                              : 'Buat password untuk keamanan akun agar '
                                    'kamu juga bisa login menggunakan email.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: NasabahThemeColors.text(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                if (widget.hasPassword) ...[
                  _buildPasswordField(
                    label: 'Password Lama',
                    hint: 'Masukkan password lama',
                    controller: _passwordLamaController,
                    tersembunyi: _sembunyikanLama,
                    onToggle: () {
                      setState(() {
                        _sembunyikanLama = !_sembunyikanLama;
                      });
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Password lama wajib diisi.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                ],

                _buildPasswordField(
                  label: 'Password Baru',
                  hint: 'Minimal 8 karakter',
                  controller: _passwordBaruController,
                  tersembunyi: _sembunyikanBaru,
                  onToggle: () {
                    setState(() {
                      _sembunyikanBaru = !_sembunyikanBaru;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Password baru wajib diisi.';
                    }

                    if (value.length < 8) {
                      return 'Password minimal 8 karakter.';
                    }

                    if (widget.hasPassword &&
                        value == _passwordLamaController.text) {
                      return 'Password baru harus berbeda.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 20),

                _buildPasswordField(
                  label: 'Konfirmasi Password Baru',
                  hint: 'Masukkan ulang password baru',
                  controller: _konfirmasiController,
                  tersembunyi: _sembunyikanKonfirmasi,
                  onToggle: () {
                    setState(() {
                      _sembunyikanKonfirmasi = !_sembunyikanKonfirmasi;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Konfirmasi password wajib diisi.';
                    }

                    if (value != _passwordBaruController.text) {
                      return 'Konfirmasi password tidak cocok.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _sedangMenyimpan ? null : _simpanPassword,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.primary.withValues(
                        alpha: 0.6,
                      ),
                      disabledForegroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _sedangMenyimpan
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            widget.hasPassword
                                ? 'Simpan Password'
                                : 'Buat Password',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                if (widget.hasPassword) ...[
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      onPressed: _sedangMenyimpan
                          ? null
                          : () {
                              Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => const LupaPasswordScreen(),
                                ),
                              );
                            },
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                      ),
                      child: const Text('Lupa Password?'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
