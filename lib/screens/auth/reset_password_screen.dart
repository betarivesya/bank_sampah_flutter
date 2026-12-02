import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_styles.dart';
import '../../services/api_service.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String email;

  const ResetPasswordScreen({super.key, required this.email});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  late final TextEditingController _emailController;
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _konfirmasiPasswordController = TextEditingController();

  bool _sembunyikanPassword = true;
  bool _sembunyikanKonfirmasi = true;

  bool _otpTerverifikasi = false;
  bool _sedangVerifikasi = false;
  bool _sedangMenyimpan = false;
  bool _sedangMengirimUlang = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.email);

    _otpController.addListener(_perubahanOtp);
  }

  void _perubahanOtp() {
    if (_otpTerverifikasi) {
      setState(() => _otpTerverifikasi = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.removeListener(_perubahanOtp);
    _otpController.dispose();
    _passwordController.dispose();
    _konfirmasiPasswordController.dispose();
    super.dispose();
  }

  Future<void> _verifikasiKode() async {
    if (_sedangVerifikasi) return;

    final otp = _otpController.text.trim();

    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      _tampilkanPesan('Masukkan kode OTP yang terdiri dari 6 digit.');
      return;
    }

    setState(() => _sedangVerifikasi = true);

    try {
      final hasil = await ApiService.verifyPasswordOtp(
        email: widget.email,
        otp: otp,
      );

      if (!mounted) return;

      if (hasil['success'] == true) {
        setState(() => _otpTerverifikasi = true);
        _tampilkanPesan(
          hasil['message']?.toString() ?? 'Kode OTP berhasil diverifikasi.',
        );
      } else {
        setState(() => _otpTerverifikasi = false);
        _tampilkanPesan(
          hasil['message']?.toString() ?? 'Kode OTP tidak valid.',
        );
      }
    } catch (e) {
      if (mounted) {
        _tampilkanPesan('Gagal memverifikasi OTP. Periksa koneksi server.');
      }
    } finally {
      if (mounted) {
        setState(() => _sedangVerifikasi = false);
      }
    }
  }

  Future<void> _simpanPasswordBaru() async {
    if (_sedangMenyimpan) return;

    final otp = _otpController.text.trim();
    final password = _passwordController.text;
    final konfirmasi = _konfirmasiPasswordController.text;

    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      _tampilkanPesan('Masukkan kode OTP 6 digit terlebih dahulu.');
      return;
    }

    if (!_otpTerverifikasi) {
      _tampilkanPesan('Verifikasi kode OTP terlebih dahulu.');
      return;
    }

    if (password.length < 8) {
      _tampilkanPesan('Password baru minimal 8 karakter.');
      return;
    }

    if (password != konfirmasi) {
      _tampilkanPesan('Konfirmasi password baru tidak sesuai.');
      return;
    }

    setState(() => _sedangMenyimpan = true);

    try {
      final hasil = await ApiService.resetPassword(
        email: widget.email,
        otp: otp,
        password: password,
        passwordConfirmation: konfirmasi,
      );

      if (!mounted) return;

      if (hasil['success'] == true) {
        _tampilkanPesan('Password berhasil diubah.');

        await Future.delayed(const Duration(milliseconds: 700));

        if (!mounted) return;

        _kembaliKeLogin();
      } else {
        setState(() => _otpTerverifikasi = false);
        _tampilkanPesan(
          hasil['message']?.toString() ?? 'Gagal mengubah password.',
        );
      }
    } catch (e) {
      if (mounted) {
        _tampilkanPesan('Gagal mengubah password. Periksa koneksi server.');
      }
    } finally {
      if (mounted) {
        setState(() => _sedangMenyimpan = false);
      }
    }
  }

  Future<void> _kirimUlangOtp() async {
    if (_sedangMengirimUlang) return;

    setState(() => _sedangMengirimUlang = true);

    try {
      final hasil = await ApiService.requestPasswordOtp(email: widget.email);

      if (!mounted) return;

      if (hasil['success'] == true) {
        _otpController.clear();
        setState(() => _otpTerverifikasi = false);
      }

      _tampilkanPesan(
        hasil['message']?.toString() ??
            (hasil['success'] == true
                ? 'Kode OTP berhasil dikirim ulang.'
                : 'Gagal mengirim ulang OTP.'),
      );
    } catch (e) {
      if (mounted) {
        _tampilkanPesan('Gagal mengirim ulang OTP. Periksa koneksi server.');
      }
    } finally {
      if (mounted) {
        setState(() => _sedangMengirimUlang = false);
      }
    }
  }

  void _tampilkanPesan(String pesan) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(pesan)));
  }

  void _kembaliKeLogin() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  InputDecoration _dekorasiInput(String hint, {Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9AA7A2), fontSize: 12),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFFAFAFA),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(7),
        borderSide: const BorderSide(color: Color(0xFFD8E0DC)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(7),
        borderSide: const BorderSide(color: AppColors.primary),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(7),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(7),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _passwordField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool tersembunyi,
    required VoidCallback onToggle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label(label),
        TextField(
          controller: controller,
          obscureText: tersembunyi,
          textInputAction: TextInputAction.next,
          decoration: _dekorasiInput(
            hint,
            suffixIcon: IconButton(
              tooltip: tersembunyi
                  ? 'Tampilkan password'
                  : 'Sembunyikan password',
              onPressed: onToggle,
              icon: Icon(
                tersembunyi
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final minHeight = constraints.maxHeight > 48
                ? constraints.maxHeight - 48
                : 0.0;

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Reset Password',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Masukkan OTP dari email dan password baru Anda.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 22),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: _otpTerverifikasi
                                ? const Color(0xFFF0FBF4)
                                : const Color(0xFFFFF8E8),
                            border: Border(
                              left: BorderSide(
                                color: _otpTerverifikasi
                                    ? AppColors.success
                                    : Colors.orange,
                                width: 2,
                              ),
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _otpTerverifikasi
                                ? 'Kode OTP berhasil diverifikasi.'
                                : 'Periksa email Anda untuk mendapatkan kode OTP.',
                            style: TextStyle(
                              color: _otpTerverifikasi
                                  ? AppColors.success
                                  : Colors.orange.shade900,
                              fontSize: 11,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _label('Email'),
                        TextField(
                          readOnly: true,
                          controller: _emailController,
                          decoration: _dekorasiInput('Email akun'),
                        ),
                        const SizedBox(height: 14),
                        _label('Kode OTP 6 digit'),
                        TextField(
                          controller: _otpController,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          maxLength: 6,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: _dekorasiInput('000000')
                              .copyWith(counterText: ''),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 44,
                          child: ElevatedButton(
                            onPressed: _sedangVerifikasi
                                ? null
                                : _verifikasiKode,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF153D38),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(7),
                              ),
                            ),
                            child: _sedangVerifikasi
                                ? const SizedBox(
                                    height: 19,
                                    width: 19,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'Verifikasi kode',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _passwordField(
                          label: 'Password baru',
                          hint: 'Minimal 8 karakter',
                          controller: _passwordController,
                          tersembunyi: _sembunyikanPassword,
                          onToggle: () => setState(
                            () => _sembunyikanPassword = !_sembunyikanPassword,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _passwordField(
                          label: 'Konfirmasi password baru',
                          hint: 'Ulangi password',
                          controller: _konfirmasiPasswordController,
                          tersembunyi: _sembunyikanKonfirmasi,
                          onToggle: () => setState(
                            () => _sembunyikanKonfirmasi =
                                !_sembunyikanKonfirmasi,
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 44,
                          child: ElevatedButton(
                            onPressed: _sedangMenyimpan
                                ? null
                                : _simpanPasswordBaru,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF153D38),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(7),
                              ),
                            ),
                            child: _sedangMenyimpan
                                ? const SizedBox(
                                    height: 19,
                                    width: 19,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'Simpan password baru',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: _sedangMengirimUlang
                              ? null
                              : _kirimUlangOtp,
                          icon: const Icon(Icons.refresh, size: 15),
                          label: Text(
                            _sedangMengirimUlang
                                ? 'Mengirim OTP...'
                                : 'Kirim ulang OTP',
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _kembaliKeLogin,
                          icon: const Icon(Icons.arrow_back, size: 15),
                          label: const Text('Kembali ke login'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
