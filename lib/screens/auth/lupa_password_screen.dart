import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_styles.dart';
import '../../services/api_service.dart';
import 'reset_password_screen.dart';

typedef PasswordOtpRequester = Future<Map<String, dynamic>> Function(
  String email,
);

class LupaPasswordScreen extends StatefulWidget {
  const LupaPasswordScreen({
    super.key,
    this.passwordOtpRequester,
  });

  final PasswordOtpRequester? passwordOtpRequester;

  @override
  State<LupaPasswordScreen> createState() => _LupaPasswordScreenState();
}

class _LupaPasswordScreenState extends State<LupaPasswordScreen> {
  final _emailController = TextEditingController();

  bool _sedangMemproses = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _kirimKodeOtp() async {
    if (_sedangMemproses) return;

    final email = _emailController.text.trim().toLowerCase();

    if (email.isEmpty) {
      _tampilkanPesan('Masukkan email terlebih dahulu.');
      return;
    }

    if (!RegExp(r'^[A-Za-z0-9._%+-]+@gmail\.com$').hasMatch(email)) {
      _tampilkanPesan(
        'Email harus menggunakan format Gmail, contoh: nama@gmail.com.',
      );
      return;
    }

    setState(() => _sedangMemproses = true);

    try {
      final requester = widget.passwordOtpRequester;

      final hasil = requester != null
          ? await requester(email)
          : await ApiService.requestPasswordOtp(email: email);

      if (!mounted) return;

      if (hasil['success'] == true) {
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => ResetPasswordScreen(email: email),
          ),
        );
      } else {
        _tampilkanPesan(
          hasil['message']?.toString() ?? 'Gagal mengirim kode OTP.',
        );
      }
    } catch (e) {
      if (mounted) {
        _tampilkanPesan('Terjadi kesalahan. Silakan coba lagi.');
      }
    } finally {
      if (mounted) {
        setState(() => _sedangMemproses = false);
      }
    }
  }

  void _tampilkanPesan(String pesan) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(pesan)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 48,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Lupa Password',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Masukkan email akun Anda untuk menerima kode OTP.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 28),
                        const Text(
                          'Email',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _kirimKodeOtp(),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[a-zA-Z0-9@._%+-]'),
                            ),
                          ],
                          decoration: InputDecoration(
                            hintText: 'contoh@email.com',
                            hintStyle: const TextStyle(
                              color: Color(0xFF9AA7A2),
                              fontSize: 12,
                            ),
                            prefixIcon: const Icon(
                              Icons.mail_outline,
                              size: 18,
                              color: AppColors.textPrimary,
                            ),
                            filled: true,
                            fillColor: const Color(0xFFFAFAFA),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(7),
                              borderSide: const BorderSide(
                                color: Color(0xFFD8E0DC),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(7),
                              borderSide: const BorderSide(
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _sedangMemproses ? null : _kirimKodeOtp,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF153D38),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(7),
                              ),
                            ),
                            child: _sedangMemproses
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'Kirim kode OTP',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextButton.icon(
                          onPressed: _sedangMemproses
                              ? null
                              : () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back, size: 15),
                          label: const Text('Kembali ke login'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Center(
                          child: Text(
                            '© ${DateTime.now().year} SIRAYA. Hak cipta dilindungi.',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                            ),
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
