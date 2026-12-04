import 'package:flutter/material.dart';

import '../../app_styles.dart';
import '../../services/api_service.dart';

import 'package:flutter/services.dart';

class PenarikanScreen extends StatefulWidget {
  final String idNasabah;

  const PenarikanScreen({super.key, required this.idNasabah});

  @override
  State<PenarikanScreen> createState() => _PenarikanScreenState();
}

class _PenarikanScreenState extends State<PenarikanScreen> {
  final TextEditingController nominalController = TextEditingController();

  double saldo = 0;
  double saldoTertahan = 0;
  bool konfirmasiPenarikan = false;
  bool sedangMemuat = true;
  bool sedangMengirim = false;
  bool sedangMembatalkan = false;
  bool sedangMengedit = false;

  List<Map<String, dynamic>> pengajuan = [];

  int halamanSekarang = 1;
  int halamanTerakhir = 1;
  int totalRiwayat = 0;
  static const int minimalPenarikan = 10000;
  static const int kelipatanPenarikan = 500;

  bool nominalValid(int nominal) {
    return nominal >= minimalPenarikan && nominal % kelipatanPenarikan == 0;
  }

  int? ambilNominal(String teks) {
    // Hanya mengambil angka
    final angka = teks.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(angka);
  }

  @override
  void initState() {
    super.initState();
    muatData();
  }

  @override
  void dispose() {
    nominalController.dispose();
    super.dispose();
  }

  String formatRupiah(num nominal) {
    final formatted = nominal
        .toStringAsFixed(0)
        .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.');

    return 'Rp$formatted';
  }

  String formatTanggal(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return '-';
    }

    final parsed = DateTime.tryParse(value.toString());

    if (parsed == null) return value.toString();

    final tanggal = parsed.day.toString().padLeft(2, '0');
    final bulan = parsed.month.toString().padLeft(2, '0');

    return '$tanggal/$bulan/${parsed.year}';
  }

  String statusLabel(dynamic value) {
    final status = (value ?? '').toString().trim().toLowerCase();

    switch (status) {
      case 'pending':
      case 'menunggu':
      case 'menunggu verifikasi':
        return 'Menunggu Verifikasi';

      case 'disetujui':
      case 'approved':
        return 'Disetujui';

      case 'ditolak':
      case 'rejected':
        return 'Ditolak';

      case 'selesai':
      case 'completed':
        return 'Selesai';

      case 'dibatalkan':
      case 'cancelled':
      case 'canceled':
        return 'Dibatalkan';

      default:
        return status.isEmpty ? 'Tidak diketahui' : value.toString();
    }
  }

  Color _warnaLatarStatus(dynamic value) {
    switch ((value ?? '').toString().trim().toLowerCase()) {
      case 'pending':
      case 'menunggu':
      case 'menunggu verifikasi':
        return Color(0xFFD88916).withValues(alpha: 0.12);

      case 'disetujui':
      case 'approved':
      case 'selesai':
      case "completed":
        return Color(0xFF298357).withValues(alpha: 0.12);

      case 'ditolak':
      case 'rejected':
        return Color(0xFFB42318).withValues(alpha: 0.10);

      case 'dibatalkan':
      case 'cancelled':
      case 'canceled':
        return Color(0xFF71847F).withValues(alpha: 0.12);

      default:
        return Color(0xFF6B7F7B).withValues(alpha: 0.10);
    }
  }

  Color _warnaTeksStatus(dynamic value) {
    switch ((value ?? '').toString().trim().toLowerCase()) {
      case 'pending':
      case 'menunggu':
      case 'menunggu verifikasi':
        return Color(0xFFD88916);

      case 'disetujui':
      case 'approved':
      case 'selesai':
      case "completed":
        return Color(0xFF166534);

      case 'ditolak':
      case 'rejected':
        return Color(0xFFB42318);

      case 'dibatalkan':
      case 'cancelled':
      case 'canceled':
        return Color(0xFF4B5563);

      default:
        return Color(0xFF6B7F7B);
    }
  }

  Future<void> muatData({int? halaman}) async {
    final targetHalaman = halaman ?? 1;

    if (mounted) {
      setState(() => sedangMemuat = true);
    }

    try {
      final hasil = await Future.wait([
        ApiService.getProfilNasabah(widget.idNasabah),
        ApiService.getRiwayatPenarikanNasabah(
          widget.idNasabah,
          page: targetHalaman,
        ),
      ]);

      final nasabah = hasil[0] as Map<String, dynamic>;
      final riwayat = hasil[1] as Map<String, dynamic>;

      final daftarPengajuan =
          riwayat['data'] as List<Map<String, dynamic>>;

      final meta = riwayat['meta'] as Map<String, dynamic>;

      final saldoServer =
          double.tryParse((nasabah['saldo'] ?? 0).toString()) ?? 0;

      final tertahan =
          double.tryParse((riwayat['saldo_tertahan'] ?? 0).toString()) ?? 0;

      final currentPage =
          int.tryParse((meta['current_page'] ?? 1).toString()) ?? 1;

      final lastPage =
          int.tryParse((meta['last_page'] ?? 1).toString()) ?? 1;

      final total =
          int.tryParse((meta['total'] ?? 0).toString()) ?? 0;

      if (!mounted) return;

      setState(() {
        saldo = saldoServer;
        saldoTertahan = tertahan;
        pengajuan = daftarPengajuan;
        halamanSekarang = currentPage;
        halamanTerakhir = lastPage;
        totalRiwayat = total;
        sedangMemuat = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => sedangMemuat = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat data penarikan: $e')),
      );
    }
  }


  Future<void> pindahHalaman(int halaman) async {
    if (sedangMemuat) return;

    if (halaman < 1 || halaman > halamanTerakhir) return;

    await muatData(halaman: halaman);
  }


  Future<void> prosesPenarikan() async {
    if (sedangMengirim) return;

    final nominal = ambilNominal(nominalController.text);

    if (nominal == null || !nominalValid(nominal)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Minimal penarikan Rp10.000 dan harus kelipatan Rp500.',
          ),
        ),
      );
      return;
    }

    final saldoTersedia = saldo - saldoTertahan;

    if (nominal > saldoTersedia) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saldo tersedia hanya ${formatRupiah(saldoTersedia)}.'),
        ),
      );
      return;
    }

    if (!konfirmasiPenarikan) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Silakan centang konfirmasi penarikan terlebih dahulu.',
          ),
        ),
      );
      return;
    }

    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Penarikan'),
        content: Text('Ajukan penarikan sebesar ${formatRupiah(nominal)}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, Ajukan'),
          ),
        ],
      ),
    );

    if (yakin != true || !mounted) return;

    setState(() => sedangMengirim = true);

    try {
      final hasil = await ApiService.ajukanPenarikan(
        nominal: nominal.toDouble(),
      );

      if (!mounted) return;

      if (hasil['success'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(hasil['message'] ?? 'Pengajuan penarikan gagal.'),
          ),
        );
        return;
      }

      nominalController.clear();

      setState(() {
        konfirmasiPenarikan = false;
      });

      await muatData();

      if (!mounted) return;

      final data = hasil['data'] as Map<String, dynamic>? ?? {};

      final kode = data['kode_verifikasi'] ?? data['kode_penarikan'] ?? '-';

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('Pengajuan Berhasil'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle,
                color: AppColors.primary,
                size: 58,
              ),
              const SizedBox(height: 14),
              const Text(
                'Pengajuan penarikan berhasil dibuat. '
                'Tunjukkan kode verifikasi kepada petugas.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: NasabahThemeColors.background(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Text('Kode Verifikasi'),
                    const SizedBox(height: 6),
                    SelectableText(
                      kode.toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(formatRupiah(nominal)),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mengajukan penarikan: $e')));
    } finally {
      if (mounted) {
        setState(() => sedangMengirim = false);
      }
    }
  }

  Future<void> batalkanPengajuan(Map<String, dynamic> item) async {
    final idPenarikan = item['id_penarikan']?.toString();

    if (idPenarikan == null || idPenarikan.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ID pengajuan penarikan tidak valid.')),
      );
      return;
    }

    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan Pengajuan'),
        content: const Text('Yakin ingin membatalkan pengajuan penarikan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Tidak'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(backgroundColor: Color(0xFFB42318)),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );

    if (yakin != true || !mounted) return;

    setState(() => sedangMembatalkan = true);

    try {
      final berhasil = await ApiService.batalkanPenarikanNasabah(
        idNasabah: widget.idNasabah,
        idPenarikan: idPenarikan,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            berhasil
                ? 'Pengajuan berhasil dibatalkan.'
                : 'Pengajuan gagal dibatalkan.',
          ),
        ),
      );

      if (berhasil) {
        await muatData();
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membatalkan pengajuan: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => sedangMembatalkan = false);
      }
    }
  }

  Future<void> editPengajuan(Map<String, dynamic> item) async {
    final idPenarikan = item['id_penarikan']?.toString();

    if (idPenarikan == null || idPenarikan.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ID pengajuan penarikan tidak valid.')),
      );
      return;
    }

    final nominalLama = double.tryParse((item['nominal'] ?? 0).toString()) ?? 0;

    final controller = TextEditingController(
      text: nominalLama.toStringAsFixed(0),
    );

    final hasilEdit = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit Nominal Penarikan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Masukkan nominal penarikan baru.'),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  prefixText: 'Rp ',
                  hintText: 'Masukkan nominal',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Minimal penarikan Rp10.000 dan berlaku kelipatan Rp500.',
                style: TextStyle(
                  fontSize: 12,
                  color: NasabahThemeColors.mutedText(dialogContext),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                final nominal = ambilNominal(controller.text);

                if (nominal == null || !nominalValid(nominal)) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Minimal penarikan Rp10.000 dan harus kelipatan Rp500.',
                      ),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, nominal);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Simpan Perubahan'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (hasilEdit == null || !mounted) return;

    setState(() => sedangMengedit = true);

    try {
      final hasil = await ApiService.updatePenarikanNasabah(
        idNasabah: widget.idNasabah,
        idPenarikan: idPenarikan,
        nominal: hasilEdit.toDouble(),
      );

      if (!mounted) return;

      if (hasil['success'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              hasil['message'] ?? 'Gagal mengubah nominal penarikan.',
            ),
          ),
        );
        return;
      }

      await muatData();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasil['message'] ?? 'Nominal penarikan berhasil diubah.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengubah nominal penarikan: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => sedangMengedit = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final saldoTersedia = (saldo - saldoTertahan).clamp(0, double.infinity);

    return Scaffold(
      backgroundColor: NasabahThemeColors.background(context),
      appBar: AppBar(
        title: const Text(
          'Pengajuan Penarikan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: NasabahThemeColors.surface(context),
        foregroundColor: NasabahThemeColors.text(context),
        elevation: 0,
      ),
      body: sedangMemuat
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: muatData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: NasabahThemeColors.surface(context),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ajukan Penarikan',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: NasabahThemeColors.text(context),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Masukkan nominal saldo yang ingin Anda tarik.',
                          style: TextStyle(
                            fontSize: 13,
                            color: NasabahThemeColors.mutedText(context),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Saldo Saat Ini'),
                              const SizedBox(height: 5),
                              Text(
                                formatRupiah(saldo),
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2D765D),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Pengajuan menunggu: ${formatRupiah(saldoTertahan)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Saldo tersedia: ${formatRupiah(saldoTersedia)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Nominal Penarikan',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: nominalController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: InputDecoration(
                            hintText: 'Masukkan nominal penarikan',
                            prefixText: 'Rp ',
                            filled: true,
                            fillColor: NasabahThemeColors.surface(context),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Minimal penarikan Rp10.000 (kelipatan Rp500)',
                          style: TextStyle(
                            fontSize: 12,
                            color: NasabahThemeColors.mutedText(context),
                          ),
                        ),
                        CheckboxListTile(
                          value: konfirmasiPenarikan,
                          onChanged: sedangMengirim
                              ? null
                              : (value) {
                                  setState(() {
                                    konfirmasiPenarikan = value ?? false;
                                  });
                                },
                          contentPadding: EdgeInsets.zero,
                          activeColor: const Color(0xFF2D765D),
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Text(
                            'Saya yakin ingin mengajukan penarikan saldo.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: sedangMengirim ? null : prosesPenarikan,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2D765D),
                              foregroundColor: Colors.white,
                            ),
                            child: sedangMengirim
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Ajukan Penarikan',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, color: AppColors.primary),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Simpan kode verifikasi dan tunjukkan kepada petugas. '
                            'Saldo dipotong setelah pengajuan disetujui.',
                            style: TextStyle(
                              fontSize: 12,
                              color: NasabahThemeColors.mutedText(context),
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Pengajuan Saya',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: NasabahThemeColors.text(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Daftar pengajuan penarikan yang pernah Anda buat.',
                    style: TextStyle(
                      fontSize: 13,
                      color: NasabahThemeColors.mutedText(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (pengajuan.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: NasabahThemeColors.surface(context),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 42,
                            color: NasabahThemeColors.mutedText(context),
                          ),
                          SizedBox(height: 10),
                          Text('Belum ada pengajuan penarikan.'),
                        ],
                      ),
                    )
                  else
                    ...pengajuan.map((item) {
                      final status = item['status']?.toString() ?? 'pending';
                      final nominal =
                          double.tryParse((item['nominal'] ?? 0).toString()) ??
                          0;
                      final kode =
                          item['kode_verifikasi'] ??
                          item['kode_penarikan'] ??
                          '-';

                      final statusNormal = status.trim().toLowerCase();
                      final bisaDibatalkan = [
                        'pending',
                        'menunggu',
                        'menunggu verifikasi',
                      ].contains(statusNormal);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: NasabahThemeColors.surface(context),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.account_balance_wallet_outlined,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    formatRupiah(nominal),
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _warnaLatarStatus(status),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    statusLabel(status),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: _warnaTeksStatus(status),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Tanggal: ${formatTanggal(item['tgl_pengajuan'] ?? item['tgl_penarikan'] ?? item['created_at'] ?? item['tanggal'])}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            const SizedBox(height: 4),
                            SelectableText(
                              'Kode verifikasi: $kode',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (bisaDibatalkan) ...[
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed:
                                        sedangMengedit || sedangMembatalkan
                                        ? null
                                        : () => editPengajuan(item),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Edit'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.primary,
                                      side: const BorderSide(
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    onPressed:
                                        sedangMembatalkan || sedangMengedit
                                        ? null
                                        : () => batalkanPengajuan(item),
                                    icon: const Icon(
                                      Icons.cancel_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Batalkan'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.red,
                                      side: const BorderSide(color: Colors.red),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      );
                    }),

                  if (pengajuan.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: NasabahThemeColors.surface(context),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Menampilkan ${pengajuan.length} dari $totalRiwayat pengajuan',
                            style: TextStyle(
                              fontSize: 12,
                              color: NasabahThemeColors.mutedText(context),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                tooltip: 'Halaman sebelumnya',
                                onPressed:
                                    halamanSekarang > 1 && !sedangMemuat
                                    ? () => pindahHalaman(
                                        halamanSekarang - 1,
                                      )
                                    : null,
                                icon: const Icon(
                                  Icons.chevron_left,
                                ),
                              ),
                              Text(
                                'Halaman $halamanSekarang dari $halamanTerakhir',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: NasabahThemeColors.text(context),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Halaman berikutnya',
                                onPressed:
                                    halamanSekarang < halamanTerakhir &&
                                        !sedangMemuat
                                    ? () => pindahHalaman(
                                        halamanSekarang + 1,
                                      )
                                    : null,
                                icon: const Icon(
                                  Icons.chevron_right,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
