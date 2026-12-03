import 'package:bank_sampah_flutter/models/nasabah_transaction_order.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Urutan transaksi nasabah', () {
    test(
      'menggunakan waktu pencatatan untuk transaksi di tanggal yang sama',
      () {
        final setoran = {
          'tanggal': '2026-12-03',
          'createdAt': '2026-12-03T10:00:00+07:00',
          'id': '01M8SF556VE5AME8H0EFM6J4CK',
        };
        final penarikan = {
          'tanggal': '2026-12-03',
          'createdAt': '2026-12-03T10:05:00+07:00',
          'id': 'trx-yw5knhppba',
        };

        expect(
          bandingkanUrutanTransaksiNasabah(penarikan, setoran),
          lessThan(0),
        );
      },
    );

    test('tidak membandingkan teks ID dengan format berbeda', () {
      final setoran = {
        'tanggal': '2026-12-03',
        'id': '01M8SF556VE5AME8H0EFM6J4CK',
      };
      final penarikan = {'tanggal': '2026-12-03', 'id': 'trx-yw5knhppba'};

      expect(bandingkanUrutanTransaksiNasabah(setoran, penarikan), 0);
    });

    test('menggunakan timestamp ULID sebagai fallback untuk tanggal saja', () {
      final setoranLebihBaru = {
        'tanggal': '2026-12-03',
        'id': '01M8SF556VE5AME8H0EFM6J4CK',
      };
      final setoranLebihLama = {
        'tanggal': '2026-12-03',
        'id': '01M8SF556VE5AME8H0EFM6J4CJ',
      };

      expect(
        bandingkanUrutanTransaksiNasabah(setoranLebihBaru, setoranLebihLama),
        lessThan(0),
      );
    });
  });
}
