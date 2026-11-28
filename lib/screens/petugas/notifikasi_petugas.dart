import 'package:flutter/material.dart';

import '../../services/api_service.dart';

class NotifikasiPetugas extends StatefulWidget {
  const NotifikasiPetugas({super.key});

  @override
  State<NotifikasiPetugas> createState() => _NotifikasiPetugasState();
}

class _NotifikasiPetugasState extends State<NotifikasiPetugas> {
  static const Color darkGreen = Color(0xFF2D765D);
  static const Color textDark = Color(0xFF17332E);
  static const Color background = Color(0xFFEDF1EF);

  List<Map<String, dynamic>> _notifikasi = [];

  bool _loading = true;
  bool _menandaiSemua = false;
  String? _error;

  int get _jumlahBelumDibaca {
    return _notifikasi.where((item) {
      return !_sudahDibaca(item);
    }).length;
  }

  @override
  void initState() {
    super.initState();
    _muatNotifikasi();
  }

  // ============================================================
  // LOAD NOTIFIKASI
  // ============================================================

  Future<void> _muatNotifikasi() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final hasil = await ApiService.getNotifikasiPetugas();

      final dynamic data = hasil['data'];

      if (data is! List) {
        throw Exception('Format data notifikasi tidak sesuai.');
      }

      if (!mounted) return;

      setState(() {
        _notifikasi = data
            .map<Map<String, dynamic>>(
              (item) => Map<String, dynamic>.from(item as Map),
            )
            .toList();

        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  // ============================================================
  // STATUS NOTIFIKASI
  // ============================================================

  bool _sudahDibaca(Map<String, dynamic> item) {
    final nilai = item['dibaca'];

    return nilai == true ||
        nilai.toString() == '1' ||
        nilai.toString().toLowerCase() == 'true';
  }

  // ============================================================
  // TANDAI SATU NOTIFIKASI
  // ============================================================

  Future<void> _tandaiDibaca(Map<String, dynamic> item) async {
    if (_sudahDibaca(item)) return;

    final id = int.tryParse(item['id'].toString());

    if (id == null) {
      _pesan('ID notifikasi tidak valid.');
      return;
    }

    try {
      await ApiService.tandaiNotifikasiPetugasDibaca(id);

      if (!mounted) return;

      setState(() {
        final index = _notifikasi.indexWhere(
          (n) => n['id'].toString() == id.toString(),
        );

        if (index != -1) {
          _notifikasi[index]['dibaca'] = true;
        }
      });
    } catch (e) {
      if (!mounted) return;

      _pesan(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  // ============================================================
  // TANDAI SEMUA NOTIFIKASI
  // ============================================================

  Future<void> _tandaiSemuaDibaca() async {
    if (_jumlahBelumDibaca == 0 || _menandaiSemua) return;

    setState(() {
      _menandaiSemua = true;
    });

    try {
      await ApiService.tandaiSemuaNotifikasiPetugasDibaca();

      if (!mounted) return;

      setState(() {
        for (final item in _notifikasi) {
          item['dibaca'] = true;
        }

        _menandaiSemua = false;
      });

      _pesan('Semua notifikasi sudah dibaca.');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _menandaiSemua = false;
      });

      _pesan(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  // ============================================================
  // FORMAT WAKTU
  // ============================================================

  String _formatWaktu(dynamic nilai) {
    if (nilai == null || nilai.toString().isEmpty) {
      return '-';
    }

    try {
      final tanggal = DateTime.parse(nilai.toString()).toLocal();

      final sekarang = DateTime.now();

      final hariIni = DateTime(sekarang.year, sekarang.month, sekarang.day);

      final tanggalNotifikasi = DateTime(
        tanggal.year,
        tanggal.month,
        tanggal.day,
      );

      final selisih = hariIni.difference(tanggalNotifikasi).inDays;

      final jam = tanggal.hour.toString().padLeft(2, '0');
      final menit = tanggal.minute.toString().padLeft(2, '0');

      if (selisih == 0) {
        return 'Hari ini, $jam:$menit';
      }

      if (selisih == 1) {
        return 'Kemarin, $jam:$menit';
      }

      if (selisih > 1 && selisih < 7) {
        return '$selisih hari lalu';
      }

      final hari = tanggal.day.toString().padLeft(2, '0');
      final bulan = tanggal.month.toString().padLeft(2, '0');

      return '$hari/$bulan/${tanggal.year}';
    } catch (_) {
      return nilai.toString();
    }
  }

  // ============================================================
  // IKON NOTIFIKASI
  // ============================================================

  IconData _ikon(String? tipe) {
    switch ((tipe ?? '').toLowerCase()) {
      case 'saldo':
        return Icons.account_balance_wallet_outlined;

      case 'setoran':
        return Icons.recycling_outlined;

      case 'penarikan':
        return Icons.payments_outlined;

      default:
        return Icons.notifications_outlined;
    }
  }

  Color _warna(String? tipe) {
    switch ((tipe ?? '').toLowerCase()) {
      case 'saldo':
        return const Color(0xFF2D765D);

      case 'setoran':
        return const Color(0xFF298357);

      case 'penarikan':
        return const Color(0xFFE58B35);

      default:
        return const Color(0xFF23619A);
    }
  }

  // ============================================================
  // PESAN
  // ============================================================

  void _pesan(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState() {
    return RefreshIndicator(
      color: darkGreen,
      onRefresh: _muatNotifikasi,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 150),
          Icon(Icons.notifications_none, size: 64, color: Color(0xFF71847F)),
          SizedBox(height: 12),
          Center(
            child: Text(
              'Belum ada notifikasi',
              style: TextStyle(fontSize: 15, color: Color(0xFF71847F)),
            ),
          ),
          SizedBox(height: 8),
          Center(
            child: Text(
              'Informasi aktivitas petugas akan muncul di sini.',
              style: TextStyle(fontSize: 12, color: Color(0xFF71847F)),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // DAFTAR NOTIFIKASI
  // ============================================================

  Widget _buildNotifikasi() {
    if (_notifikasi.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      color: darkGreen,
      onRefresh: _muatNotifikasi,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: _notifikasi.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = _notifikasi[index];

          final tipe = item['tipe']?.toString();
          final warna = _warna(tipe);
          final dibaca = _sudahDibaca(item);

          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _tandaiDibaca(item),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: dibaca ? Colors.white : const Color(0xFFE6F5ED),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: dibaca
                      ? const Color(0xFFEDF1EF)
                      : const Color(0xFFD1FAE5),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: warna.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_ikon(tipe), color: warna, size: 22),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                item['judul']?.toString() ?? 'Notifikasi',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: dibaca
                                      ? FontWeight.w600
                                      : FontWeight.bold,
                                  color: textDark,
                                ),
                              ),
                            ),

                            if (!dibaca) ...[
                              const SizedBox(width: 6),
                              Container(
                                width: 8,
                                height: 8,
                                margin: const EdgeInsets.only(top: 5),
                                decoration: const BoxDecoration(
                                  color: darkGreen,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ],
                        ),

                        const SizedBox(height: 5),

                        Text(
                          item['pesan']?.toString() ?? '',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF71847F),
                            height: 1.4,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          _formatWaktu(item['created_at']),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF71847F),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,

        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: textDark),
          onPressed: () => Navigator.pop(context),
        ),

        title: const Text(
          'Notifikasi',
          style: TextStyle(
            color: textDark,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),

        actions: [
          if (_jumlahBelumDibaca > 0)
            TextButton(
              onPressed: _menandaiSemua ? null : _tandaiSemuaDibaca,
              child: _menandaiSemua
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      'Baca semua',
                      style: TextStyle(fontSize: 11, color: darkGreen),
                    ),
            ),
        ],
      ),

      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: darkGreen),
                  )
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cloud_off_outlined,
                            size: 48,
                            color: Color(0xFF71847F),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Color(0xFF71847F)),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _muatNotifikasi,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba lagi'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: darkGreen,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : _buildNotifikasi(),
          ),
        ],
      ),
    );
  }
}
