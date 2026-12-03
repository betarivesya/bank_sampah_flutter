DateTime? _ulidTimestamp(String? id) {
  if (id == null || id.length != 26) return null;

  const alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  final prefix = id.substring(0, 10).toUpperCase();
  var timestamp = 0;

  for (final character in prefix.split('')) {
    final value = alphabet.indexOf(character);
    if (value < 0) return null;
    timestamp = (timestamp << 5) | value;
  }

  if (timestamp > 0xFFFFFFFFFFFF) return null;
  return DateTime.fromMillisecondsSinceEpoch(timestamp, isUtc: true);
}

DateTime? _timestampPresisi(String? value) {
  if (value == null || value.length <= 10) return null;
  return DateTime.tryParse(value);
}

DateTime? _waktuPresisi(Map<String, dynamic> transaksi) {
  final waktuDibuat = _timestampPresisi(transaksi['createdAt']?.toString());
  if (waktuDibuat != null) return waktuDibuat;

  final waktuTanggal = _timestampPresisi(transaksi['tanggal']?.toString());
  if (waktuTanggal != null) return waktuTanggal;

  return _ulidTimestamp(transaksi['id']?.toString());
}

int bandingkanUrutanTransaksiNasabah(
  Map<String, dynamic> a,
  Map<String, dynamic> b,
) {
  final waktuA = _waktuPresisi(a);
  final waktuB = _waktuPresisi(b);

  if (waktuA != null && waktuB != null) {
    final perbandinganWaktu = waktuB.compareTo(waktuA);
    if (perbandinganWaktu != 0) return perbandinganWaktu;
  }

  final idA = a['id']?.toString();
  final idB = b['id']?.toString();
  if (waktuA != null &&
      waktuB != null &&
      _ulidTimestamp(idA) != null &&
      _ulidTimestamp(idB) != null) {
    return idB!.compareTo(idA!);
  }

  final tanggalA = DateTime.tryParse(
    a['tanggal']?.toString() ?? a['createdAt']?.toString() ?? '',
  );
  final tanggalB = DateTime.tryParse(
    b['tanggal']?.toString() ?? b['createdAt']?.toString() ?? '',
  );

  if (tanggalA == null && tanggalB != null) return 1;
  if (tanggalA != null && tanggalB == null) return -1;
  if (tanggalA != null && tanggalB != null) {
    final perbandinganTanggal = DateTime(
      tanggalB.year,
      tanggalB.month,
      tanggalB.day,
    ).compareTo(DateTime(tanggalA.year, tanggalA.month, tanggalA.day));
    if (perbandinganTanggal != 0) return perbandinganTanggal;
  }

  return 0;
}
