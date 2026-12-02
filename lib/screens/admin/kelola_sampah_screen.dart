import 'package:flutter/material.dart';

import '../../app_styles.dart';
import '../../models/jenis_sampah_model.dart';
import '../../services/api_service.dart';

import 'package:flutter/services.dart';

class KelolaSampahScreen extends StatefulWidget {
  const KelolaSampahScreen({super.key});

  @override
  State<KelolaSampahScreen> createState() => _KelolaSampahScreenState();
}

class _KelolaSampahScreenState extends State<KelolaSampahScreen> {
  final TextEditingController _searchController = TextEditingController();

  final _hargaInputFormatter = FilteringTextInputFormatter.allow(
    RegExp(r'[0-9.,]'),
  );

  double? _parseHarga(String value) {
    final normalized = value.trim().replaceAll(',', '.');
    return double.tryParse(normalized);
  }

  String _selectedStatus = 'Semua Status';

  List<JenisSampah> _dataSampah = [];

  bool _isLoading = true;

  int _currentPage = 1;
  static const int _itemsPerPage = 5;

  // ==========================================================
  // LOAD DATA API
  // ==========================================================

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final data = await ApiService.getSemuaJenisSampah();

      if (!mounted) return;

      setState(() {
        _dataSampah = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil data: ${e.toString()}')),
      );
    }
  }

  // ==========================================================
  // FORMAT RUPIAH
  // ==========================================================

  String _formatRupiah(double value) {
    String hasil = value.toStringAsFixed(2);

    // Hilangkan angka nol yang tidak diperlukan di belakang desimal.
    hasil = hasil.replaceFirst(RegExp(r'\.?0+$'), '');

    // Gunakan koma sebagai pemisah desimal.
    hasil = hasil.replaceAll('.', '.');

    return 'Rp$hasil';
  }

  // ==========================================================
  // FILTER DATA
  // ==========================================================

  List<JenisSampah> get _filteredData {
    final keyword = _searchController.text.toLowerCase().trim();

    return _dataSampah.where((item) {
      final jenis = item.namaSampah.toLowerCase();

      final status = item.status ? 'Aktif' : 'Nonaktif';

      final cocokSearch = keyword.isEmpty || jenis.contains(keyword);

      final cocokStatus =
          _selectedStatus == 'Semua Status' || status == _selectedStatus;

      return cocokSearch && cocokStatus;
    }).toList();
  }

  Future<bool> _namaSudahTerdaftar(
    String nama, {
    String? kecualiId,
  }) async {
    final daftar = await ApiService.getSemuaJenisSampah();

    final namaNormal = nama.trim().toLowerCase();

    return daftar.any((item) {
      return item.idJenisSampah != kecualiId &&
          item.namaSampah.trim().toLowerCase() == namaNormal;
    });
  }

  List<JenisSampah> get _paginatedData {
    final data = _filteredData;

    final startIndex = (_currentPage - 1) * _itemsPerPage;

    if (startIndex >= data.length) {
      return [];
    }

    final endIndex = (startIndex + _itemsPerPage)
        .clamp(0, data.length);

    return data.sublist(startIndex, endIndex);
  }

  int get _totalPages {
    return (_filteredData.length / _itemsPerPage).ceil();
  }

  // ==========================================================
  // TAMBAH / EDIT DATA
  // ==========================================================

  void _showFormDialog({JenisSampah? data}) {
    final bool isEdit = data != null;

    final jenisController = TextEditingController(
      text: isEdit ? data.namaSampah : '',
    );

    final hargaController = TextEditingController(
      text: isEdit ? data.hargaPerGram.toString() : '',
    );

    String selectedStatus = isEdit && data.status ? 'Aktif' : 'Nonaktif';

    if (!isEdit) {
      selectedStatus = 'Aktif';
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                isEdit ? 'Edit Sampah' : 'Tambah Jenis Sampah',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF17332E),
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Jenis Sampah',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 8),

                    TextField(
                      controller: jenisController,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[a-zA-ZÀ-ÿ\s()]'),
                        ),
                      ],
                      decoration: InputDecoration(
                        hintText: 'Contoh: Botol Plastik',
                        prefixIcon: const Icon(Icons.recycling_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Harga per gram',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 8),

                    TextField(
                      controller: hargaController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [_hargaInputFormatter],
                      decoration: InputDecoration(
                        hintText: 'Contoh: 0.5',
                        prefixText: 'Rp ',
                        prefixIcon: const Icon(Icons.payments_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Status',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 8),

                    DropdownButtonFormField<String>(
                      value: selectedStatus,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.toggle_on_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Aktif', child: Text('Aktif')),
                        DropdownMenuItem(
                          value: 'Nonaktif',
                          child: Text('Nonaktif'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;

                        setDialogState(() {
                          selectedStatus = value;
                        });
                      },
                    ),
                  ],
                ),
              ),

              actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: Color(0xFF71847F)),
                  ),
                ),

                ElevatedButton(
                  onPressed: () async {
                    final jenis = jenisController.text.trim();

                    final hargaText = hargaController.text.trim();

                    if (jenis.isEmpty || hargaText.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Jenis sampah dan harga wajib diisi.'),
                        ),
                      );

                      return;
                    }

                    final harga = _parseHarga(hargaText);

                    if (harga == null || harga <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Harga harus berupa angka yang valid.'),
                        ),
                      );

                      return;
                    }

                    final duplikat = await _namaSudahTerdaftar(
                      jenis,
                      kecualiId: isEdit ? data.idJenisSampah : null,
                    );

                    if (duplikat) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Nama jenis sampah sudah terdaftar.'),
                          backgroundColor: Color(0xFFB42318),
                        ),
                      );

                      return;
                    }

                    final status = selectedStatus == 'Aktif';

                    try {
                      if (isEdit) {
                        await ApiService.updateJenisSampah(
                          id: data.idJenisSampah,
                          namaSampah: jenis,
                          hargaPerGram: harga,
                          status: status,
                        );
                      } else {
                        await ApiService.tambahJenisSampah(
                          namaSampah: jenis,
                          hargaPerGram: harga,
                          status: status,
                        );
                      }

                      if (!mounted) return;

                      Navigator.pop(dialogContext);

                      await _loadData();

                      if (!mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isEdit
                                ? 'Data sampah berhasil diperbarui.'
                                : 'Jenis sampah berhasil ditambahkan.',
                          ),
                        ),
                      );
                    } catch (e) {
                      if (!mounted) return;

                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(e.toString())));
                    }
                  },

                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  child: const Text(
                    'Simpan',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ==========================================================
  // HAPUS DATA
  // ==========================================================

  void _showDeleteDialog(JenisSampah data) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: Color(0xFFD88916).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text(
                    '!',
                    style: TextStyle(
                      color: Color(0xFFD88916),
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              const Text(
                'Hapus Data?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF17332E),
                ),
              ),

              const SizedBox(height: 10),

              Text(
                'Yakin ingin menghapus '
                '${data.namaSampah}? '
                'Data yang dihapus tidak dapat '
                'digunakan lagi.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF71847F),
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ],
          ),

          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'Batal',
                style: TextStyle(color: Color(0xFF71847F)),
              ),
            ),

            ElevatedButton(
              onPressed: () async {
                try {
                  await ApiService.deleteJenisSampah(
                    idJenisSampah: data.idJenisSampah,
                    idHarga: data.idHarga,
                  );

                  if (!mounted) return;

                  Navigator.pop(dialogContext);

                  await _loadData();

                  if (!mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Data sampah berhasil dihapus.'),
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;

                  Navigator.pop(dialogContext);

                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },

              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),

              child: const Text(
                'Ya, Lanjutkan',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  // ==========================================================
  // STATUS BADGE
  // ==========================================================

  Widget _buildStatusBadge(bool status) {
    final bool aktif = status;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: aktif
            ? Color(0xFF298357).withValues(alpha: 0.10)
            : Color(0xFFB42318).withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        aktif ? 'Aktif' : 'Nonaktif',
        style: TextStyle(
          color: aktif ? Color(0xFF166534) : Color(0xFFB42318),
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ==========================================================
  // CARD DATA SAMPAH
  // ==========================================================

  Widget _buildSampahCard(JenisSampah item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.recycling_outlined,
              color: Color(0xFF2D765D),
              size: 25,
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.namaSampah,
                  style: const TextStyle(
                    color: Color(0xFF17332E),
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  '${_formatRupiah(item.hargaPerGram)} / gram',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 7),

                _buildStatusBadge(item.status),
              ],
            ),
          ),

          Row(
            children: [
              IconButton(
                tooltip: 'Edit',
                onPressed: () {
                  _showFormDialog(data: item);
                },
                icon: const Icon(
                  Icons.edit_outlined,
                  color: Color(0xFF2D765D),
                  size: 21,
                ),
              ),

              IconButton(
                tooltip: 'Hapus',
                onPressed: () {
                  _showDeleteDialog(item);
                },
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFB42318),
                  size: 21,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final data = _filteredData;
    final halamanData = _paginatedData;
    final totalHalaman = _totalPages;

    return Container(
      color: AppColors.background,
      child: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kelola Jenis Sampah',
                        style: TextStyle(
                          color: Color(0xFF17332E),
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Atur jenis dan harga sampah',
                        style: TextStyle(
                          color: Color(0xFF71847F),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                ElevatedButton.icon(
                  onPressed: () {
                    _showFormDialog();
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            TextField(
              controller: _searchController,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-ZÀ-ÿ\s()]')),
              ],
              onChanged: (_) {
                setState(() {
                  _currentPage = 1;
                });
              },
              decoration: InputDecoration(
                hintText: 'Cari jenis sampah...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();

                          setState(() {
                            _currentPage = 1;
                          });
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),

            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              value: _selectedStatus,
              decoration: InputDecoration(
                labelText: 'Status',
                prefixIcon: const Icon(Icons.filter_list_rounded),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Semua Status',
                  child: Text('Semua Status'),
                ),
                DropdownMenuItem(value: 'Aktif', child: Text('Aktif')),
                DropdownMenuItem(value: 'Nonaktif', child: Text('Nonaktif')),
              ],
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  _selectedStatus = value;
                  _currentPage = 1;
                });
              },
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                const Text(
                  'Daftar Sampah',
                  style: TextStyle(
                    color: Color(0xFF17332E),
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(width: 8),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${data.length}',
                    style: const TextStyle(
                      color: Color(0xFF2D765D),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (data.isEmpty)
              Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.search_off_rounded,
                      size: 45,
                      color: Color(0xFF71847F),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Data tidak ditemukan',
                      style: TextStyle(
                        color: Color(0xFF71847F),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              ...halamanData.map((item) => _buildSampahCard(item)),

              if (totalHalaman > 1) ...[
                const SizedBox(height: 8),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: _currentPage > 1
                          ? () {
                              setState(() {
                                _currentPage--;
                              });
                            }
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),

                    Text(
                      'Halaman $_currentPage dari $totalHalaman',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF17332E),
                      ),
                    ),

                    IconButton(
                      onPressed: _currentPage < totalHalaman
                          ? () {
                              setState(() {
                                _currentPage++;
                              });
                            }
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ],
            ],

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
