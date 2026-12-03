import 'package:bank_sampah_flutter/screens/auth/lupa_password_screen.dart';
import 'package:bank_sampah_flutter/screens/nasabah/ubah_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ubah password opens forgot password screen', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: UbahPasswordScreen(idNasabah: 'test-ulid', hasPassword: true),
      ),
    );

    await tester.tap(find.text('Lupa Password?'));
    await tester.pumpAndSettle();

    expect(
      find.text('Masukkan email akun Anda untuk menerima kode OTP.'),
      findsOneWidget,
    );
  });

  testWidgets('Google account can create a password without old password', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: UbahPasswordScreen(idNasabah: 'test-ulid', hasPassword: false),
      ),
    );

    expect(find.text('Buat Password'), findsNWidgets(2));
    expect(find.text('Password Lama'), findsNothing);
    expect(
      find.text(
        'Buat password untuk keamanan akun agar kamu juga bisa login menggunakan email.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('email submission opens OTP reset form', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LupaPasswordScreen(
          passwordOtpRequester: (email) async {
            return {
              'success': true,
              'message': 'Kode OTP berhasil dikirim.',
            };
          },
        ),
      ),
    );

    expect(find.text('Lupa Password'), findsOneWidget);
    expect(
      find.text('Masukkan email akun Anda untuk menerima kode OTP.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField).first, 'nasabah@gmail.com');
    await tester.tap(find.text('Kirim kode OTP'));
    await tester.pumpAndSettle();

    expect(find.text('Reset Password'), findsOneWidget);
    expect(find.text('Kode OTP 6 digit'), findsOneWidget);
    expect(find.text('Password baru'), findsOneWidget);
    expect(find.text('Konfirmasi password baru'), findsOneWidget);

    final emailField = tester.widget<TextField>(find.byType(TextField).first);
    expect(emailField.controller?.text, 'nasabah@gmail.com');
    expect(emailField.readOnly, isTrue);
  });
}
