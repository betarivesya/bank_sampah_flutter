import 'package:bank_sampah_flutter/models/nasabah_identity.dart';
import 'package:bank_sampah_flutter/models/setoran_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Nasabah ULID handling', () {
    test('uses profile ULID from login, not users.id', () {
      final identity = NasabahIdentity.fromLoginJson({
        'id': '01m8s7y3j8dn7xmca4x8v2s9rq',
        'id_nasabah': '01m8s8fxtraedzgm1k1spw4q60',
        'role': 'nasabah',
      });

      expect(identity.idNasabah, '01m8s8fxtraedzgm1k1spw4q60');
      expect(identity.idNasabah, isA<String>());
    });

    test('does not mistake users.id for a missing Nasabah profile ID', () {
      final identity = NasabahIdentity.fromLoginJson({
        'id': '01m8s7y3j8dn7xmca4x8v2s9rq',
        'role': 'nasabah',
      });

      expect(identity.idNasabah, isEmpty);
    });

    test('parses Nasabah setoran response ULIDs as strings', () {
      final setoran = SetoranModel.fromJson({
        'id_setoran': '01m8sf556ve5ame8h0efm6j4ck',
        'id_pengguna_nasabah': '01m8s8fxtraedzgm1k1spw4q60',
        'id_pengguna_petugas': '01m8sf3e0v0pc478vym8kzasve',
        'nama_nasabah': 'Nasabah Uji',
        'nama_petugas': 'Petugas Uji',
        'jenis_sampah': [
          {
            'id_jenis_sampah': '01m8sad1xrtsq2kszwc78bfy35',
            'nama_sampah': 'Kardus',
            'total_berat': 2500,
            'harga_per_gram': 1,
            'total_nilai': 2500,
          },
        ],
        'total_berat': 2500,
        'harga_per_gram': 1,
        'total_nilai': 2500,
        'tgl_setoran': '2026-12-03',
        'status': 'selesai',
      });

      expect(setoran.idSetoran, '01m8sf556ve5ame8h0efm6j4ck');
      expect(setoran.idNasabah, '01m8s8fxtraedzgm1k1spw4q60');
      expect(setoran.idPetugas, '01m8sf3e0v0pc478vym8kzasve');
      expect(
        setoran.rincian.single.idJenisSampah,
        '01m8sad1xrtsq2kszwc78bfy35',
      );
      expect(setoran.idSetoran, isA<String>());
      expect(setoran.totalBerat, 2500);
      expect(setoran.totalNilai, 2500);
    });
  });
}
