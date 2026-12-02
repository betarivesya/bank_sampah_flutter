import 'package:flutter_test/flutter_test.dart';
import 'package:bank_sampah_flutter/models/jenis_sampah_model.dart';
import 'package:bank_sampah_flutter/models/setoran_model.dart';

void main() {
  group('Petugas ULID API models', () {
    test('parses jenis sampah and nested harga ULIDs as strings', () {
      final jenis = JenisSampah.fromJson({
        'id_jenis_sampah': '01m8s7ztjaw2brjh0ny5ttffvw',
        'nama_sampah': 'Kardus Uji ULID',
        'status': 1,
        'harga': [
          {
            'id_harga': '01m8s88grbwpy4jmdjv7knz93b',
            'id_jenis_sampah': '01m8s7ztjaw2brjh0ny5ttffvw',
            'harga_per_gram': '1.00',
            'status': 1,
          },
        ],
      });

      expect(jenis.idJenisSampah, '01m8s7ztjaw2brjh0ny5ttffvw');
      expect(jenis.idHarga, '01m8s88grbwpy4jmdjv7knz93b');
      expect(jenis.idJenisSampah, isA<String>());
      expect(jenis.hargaPerGram, 1.0);
    });

    test('parses Petugas setoran IDs and harga_per_gram detail', () {
      final setoran = SetoranModel.fromJson({
        'id_setoran': '01m8sf556ve5ame8h0efm6j4ck',
        'id_pengguna_nasabah': '01m8s8fxtraedzgm1k1spw4q60',
        'id_pengguna_petugas': '01m8sf3e0v0pc478vym8kzasve',
        'nama_nasabah': 'tes ubah',
        'nama_petugas': 'petugas 2',
        'nama_sampah': 'Dupleks',
        'jenis_sampah': [
          {
            'id_jenis_sampah': '01m8sad1xrtsq2kszwc78bfy35',
            'nama_sampah': 'Dupleks',
            'total_berat': 13332,
            'harga_per_gram': 2,
            'total_nilai': 26664,
          },
        ],
        'total_berat': 13332,
        'harga_per_gram': 2,
        'total_nilai': 26664,
        'tgl_setoran': '2026-12-02',
        'status': 'approved',
      });

      expect(setoran.idSetoran, '01m8sf556ve5ame8h0efm6j4ck');
      expect(setoran.idNasabah, '01m8s8fxtraedzgm1k1spw4q60');
      expect(setoran.idPetugas, '01m8sf3e0v0pc478vym8kzasve');
      expect(setoran.idJenisSampah, '01m8sad1xrtsq2kszwc78bfy35');
      expect(setoran.idSetoran, isA<String>());
      expect(setoran.totalBerat, 13332);
      expect(setoran.hargaPerKg, 2000);
      expect(setoran.totalNilai, 26664);
      expect(setoran.rincian.single.hargaPerKg, 2000);
      expect(setoran.rincian.single.totalNilai, 26664);
    });
  });
}
