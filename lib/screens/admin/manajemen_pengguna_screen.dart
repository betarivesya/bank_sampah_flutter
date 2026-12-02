import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/api_service.dart';

// ============================================================
// HALAMAN MANAJEMEN PENGGUNA
// ============================================================

class ManajemenPenggunaScreen extends StatefulWidget {
  const ManajemenPenggunaScreen({super.key});

  @override
  State<ManajemenPenggunaScreen> createState() =>
      _ManajemenPenggunaScreenState();
}

class _ManajemenPenggunaScreenState extends State<ManajemenPenggunaScreen> {
  // ============================================================
  // WARNA
  // ============================================================

  static const Color darkGreen = Color(0xFF123D36);
  static const Color primaryGreen = Color(0xFF065F46);
  static const Color background = Color(0xFFF3F4F6);
  static const Color textDark = Color(0xFF111827);
  static const Color textGrey = Color(0xFF6B7280);

  // ============================================================
  // CONTROLLER SEARCH
  // ============================================================

  final TextEditingController searchController = TextEditingController();

  // ============================================================
  // FILTER
  // ============================================================

  String selectedRoleFilter = 'Semua';
  String selectedStatusFilter = 'Semua';

  // ============================================================
  // DATA PENGGUNA
  // ============================================================

  List<Map<String, dynamic>> users = [];

  bool isLoading = true;

  int currentPage = 1;
  static const int itemsPerPage = 10;

  // ============================================================
  // INIT STATE
  // ============================================================

  @override
  void initState() {
    super.initState();

    searchController.addListener(() {
      setState(() {
        currentPage = 1;
      });
    });

    _loadUsers();
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // ============================================================
  // MENGAMBIL DATA PENGGUNA DARI API
  // ============================================================

  Future<void> _loadUsers() async {
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final data = await ApiService.getPengguna();

      if (!mounted) return;

      setState(() {
        users = data.map((user) {
          print('DATA PENGGUNA: $user');

          return {
            'id': user['id'],
            'nama': user['nama'] ?? '',
            'email': user['email'] ?? '',
            'telepon': user['telepon'] ?? '-',
            'role': user['role'] ?? '',
            'status': user['status'] == true ? 'Aktif' : 'Nonaktif',
            'protected': user['protected'] == true,
          };
        }).toList();

        final halamanTerakhir = totalPages;

        if (currentPage > halamanTerakhir) {
          currentPage = halamanTerakhir == 0 ? 1 : halamanTerakhir;
        }

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil data pengguna: $e'),
          backgroundColor: Color(0xFFB42318),
        ),
      );
    }
  }

  // ============================================================
  // FILTER PENCARIAN
  // ============================================================

  List<Map<String, dynamic>> get filteredUsers {
    final keyword = searchController.text.trim().toLowerCase();

    return users.where((user) {
      final nama = user['nama']?.toString().toLowerCase() ?? '';
      final email = user['email']?.toString().toLowerCase() ?? '';
      final role = user['role']?.toString().toLowerCase() ?? '';
      final status = user['status']?.toString() ?? '';

      final cocokSearch =
          keyword.isEmpty ||
          nama.contains(keyword) ||
          email.contains(keyword) ||
          role.contains(keyword);

      final cocokRole =
          selectedRoleFilter == 'Semua' ||
          role == selectedRoleFilter.toLowerCase();

      final cocokStatus =
          selectedStatusFilter == 'Semua' || status == selectedStatusFilter;

      return cocokSearch && cocokRole && cocokStatus;
    }).toList();
  }

  // ============================================================
  // PAGINATION
  // ============================================================

  List<Map<String, dynamic>> get paginatedUsers {
    final data = filteredUsers;

    final startIndex = (currentPage - 1) * itemsPerPage;

    if (startIndex >= data.length) {
      return [];
    }

    final endIndex = (startIndex + itemsPerPage)
        .clamp(0, data.length);

    return data.sublist(startIndex, endIndex);
  }

  int get totalPages {
    return (filteredUsers.length / itemsPerPage).ceil();
  }

  // ============================================================
  // STATISTIK
  // ============================================================

  int get totalUsers => users.length;

  int get totalAdmin {
    return users.where((user) {
      final role = user['role'].toString().toLowerCase();
      return role == 'admin' || role == 'superadmin';
    }).length;
  }

  int get totalPetugas {
    return users
        .where((user) => user['role'].toString().toLowerCase() == 'petugas')
        .length;
  }

  int get totalNasabah {
    return users
        .where((user) => user['role'].toString().toLowerCase() == 'nasabah')
        .length;
  }

  // ============================================================
  // TAMBAH PENGGUNA
  // ============================================================

  void showAddUserDialog() {
    final namaController = TextEditingController();
    final teleponController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();

    String selectedRole = 'Nasabah';

    bool obscurePassword = true;

    showDialog(
      context: context,
      builder: (dialogContext) {
        bool isSaving = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Tambah Pengguna',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // NAMA LENGKAP
                    TextField(
                      controller: namaController,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r"[a-zA-Z0-9 ._(),'()-]"),
                        ),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Nama Lengkap',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // NOMOR TELEPON
                    TextField(
                      controller: teleponController,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(13),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Nomor Telepon',
                        prefixIcon: Icon(Icons.phone_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // EMAIL
                    TextField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[a-zA-Z0-9@._+-]'),
                        ),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // PASSWORD
                    TextField(
                      controller: passwordController,
                      obscureText: obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: obscurePassword
                              ? 'Tampilkan password'
                              : 'Sembunyikan password',
                          icon: Icon(
                            obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () {
                            setDialogState(() {
                              obscurePassword = !obscurePassword;
                            });
                          },
                        ),
                        border: const OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // ROLE
                    DropdownButtonFormField<String>(
                      value: selectedRole,
                      decoration: const InputDecoration(
                        labelText: 'Pilih Role',
                        prefixIcon: Icon(Icons.badge_outlined),
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Admin', child: Text('Admin')),
                        DropdownMenuItem(
                          value: 'Petugas',
                          child: Text('Petugas'),
                        ),
                        DropdownMenuItem(
                          value: 'Nasabah',
                          child: Text('Nasabah'),
                        ),
                      ],
                      onChanged: isSaving
                          ? null
                          : (value) {
                              if (value != null) {
                                setDialogState(() {
                                  selectedRole = value;
                                });
                              }
                            },
                    ),

                    const SizedBox(height: 12),
                  ],
                ),
              ),
              actions: [
                // TOMBOL BATAL
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Batal'),
                ),

                // TOMBOL SIMPAN
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: darkGreen,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (namaController.text.trim().isEmpty ||
                              teleponController.text.trim().isEmpty ||
                              emailController.text.trim().isEmpty ||
                              passwordController.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Semua data harus diisi.'),
                                backgroundColor: Color(0xFFB42318),
                              ),
                            );
                            return;
                          }

                          if (teleponController.text.trim().length < 10 ||
                              teleponController.text.trim().length > 13) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Nomor telepon harus terdiri dari 10-13 angka.',
                                ),
                                backgroundColor: Color(0xFFB42318),
                              ),
                            );
                            return;
                          }

                          if (!RegExp(r'^[a-zA-Z0-9._+-]+@gmail\.com$')
                              .hasMatch(
                                emailController.text.trim().toLowerCase(),
                              )) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Email harus menggunakan format Gmail, contoh: nama@gmail.com.',
                                ),
                                backgroundColor: Color(0xFFB42318),
                              ),
                            );
                            return;
                          }

                          if (passwordController.text.length < 8) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Password minimal 8 karakter.'),
                                backgroundColor: Color(0xFFB42318),
                              ),
                            );
                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            final hasil = await ApiService.tambahPengguna(
                              nama: namaController.text.trim(),
                              telepon: teleponController.text.trim(),
                              email: emailController.text.trim(),
                              password: passwordController.text,
                              role: selectedRole,
                            );

                            if (!mounted) return;

                            Navigator.pop(dialogContext);

                            await _loadUsers();

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  hasil['message']?.toString() ?? 'Pengguna berhasil disimpan.',
                                ),
                                backgroundColor: primaryGreen,
                              ),
                            );
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                            });

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Gagal menambahkan pengguna: $e'),
                                backgroundColor: Color(0xFFB42318),
                              ),
                            );
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ============================================================
  // EDIT PENGGUNA
  // ============================================================

  void showEditUserDialog(Map<String, dynamic> user) {
    final namaController = TextEditingController(
      text: user['nama']?.toString() ?? '',
    );

    final teleponController = TextEditingController(
      text: user['telepon']?.toString() == '-'
          ? ''
          : user['telepon']?.toString() ?? '',
    );

    final isProtected = user['protected'] == true;

    String selectedRole = user['role']?.toString() ?? 'Nasabah';
    String selectedStatus = user['status']?.toString() ?? 'Aktif';

    showDialog(
      context: context,
      builder: (dialogContext) {
        bool isSaving = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Edit Pengguna',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // NAMA LENGKAP EDIT
                    TextField(
                      controller: namaController,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r"[a-zA-Z0-9 ._(),'()-]"),
                        ),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Nama Lengkap',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // NOMOR TELEPON EDIT
                    TextField(
                      controller: teleponController,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(13),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Nomor Telepon',
                        prefixIcon: Icon(Icons.phone_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // ROLE DAN STATUS HANYA UNTUK PENGGUNA BIASA
                    if (!isProtected) ...[
                      // ROLE EDIT
                      DropdownButtonFormField<String>(
                        value: selectedRole,
                        decoration: const InputDecoration(
                          labelText: 'Role',
                          prefixIcon: Icon(Icons.badge_outlined),
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Admin',
                            child: Text('Admin'),
                          ),
                          DropdownMenuItem(
                            value: 'Petugas',
                            child: Text('Petugas'),
                          ),
                          DropdownMenuItem(
                            value: 'Nasabah',
                            child: Text('Nasabah'),
                          ),
                        ],
                        onChanged: isSaving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    selectedRole = value;
                                  });
                                }
                              },
                      ),

                      const SizedBox(height: 12),

                      // STATUS EDIT
                      DropdownButtonFormField<String>(
                        value: selectedStatus,
                        decoration: const InputDecoration(
                          labelText: 'Status Akun',
                          prefixIcon: Icon(Icons.toggle_on_outlined),
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Aktif',
                            child: Text('Aktif'),
                          ),
                          DropdownMenuItem(
                            value: 'Nonaktif',
                            child: Text('Nonaktif'),
                          ),
                        ],
                        onChanged: isSaving
                            ? null
                            : (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    selectedStatus = value;
                                  });
                                }
                              },
                      ),
                    ],
                  ],
                ),
              ),

              // TOMBOL
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text('Batal'),
                ),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: darkGreen,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (namaController.text.trim().isEmpty ||
                              teleponController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Nama dan nomor telepon harus diisi.',
                                ),
                                backgroundColor: Color(0xFFB42318),
                              ),
                            );
                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            await ApiService.updatePengguna(
                              id: user['id'].toString(),
                              nama: namaController.text.trim(),
                              telepon: teleponController.text.trim(),
                              role: isProtected ? 'superadmin' : selectedRole,
                              status: isProtected
                                  ? true
                                  : selectedStatus == 'Aktif',
                            );

                            if (!mounted || !dialogContext.mounted) return;

                              Navigator.pop(dialogContext);

                            await _loadUsers();

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Data pengguna berhasil diperbarui.',
                                ),
                                backgroundColor: primaryGreen,
                              ),
                            );
                          } catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                isSaving = false;
                              });
                            }

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Gagal memperbarui pengguna: $e'),
                                backgroundColor: const Color(0xFFB42318),
                              ),
                            );
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Simpan Perubahan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ============================================================
  // HAPUS PENGGUNA
  // ============================================================

  void showDeleteUserDialog(Map<String, dynamic> user) {
    if (user['protected'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akun Superadmin tidak dapat dihapus.'),
          backgroundColor: Color(0xFFD88916),
        ),
      );

      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Hapus Pengguna',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text('Apakah kamu yakin ingin menghapus ${user['nama']}?'),
          actions: [
            // ==================================================
            // BATAL
            // ==================================================

            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Batal'),
            ),

            // ==================================================
            // HAPUS
            // ==================================================
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFFB42318),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                try {
                  await ApiService.deletePengguna(
                    user['id'].toString(),
                  );

                  if (!mounted) return;

                  Navigator.pop(dialogContext);

                  await _loadUsers();

                  if (!mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Pengguna berhasil dihapus.'),
                      backgroundColor: primaryGreen,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;

                  Navigator.pop(dialogContext);

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal menghapus pengguna: $e'),
                      backgroundColor: Color(0xFFB42318),
                    ),
                  );
                }
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadUsers,
          color: primaryGreen,

          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),

            padding: const EdgeInsets.only(bottom: 100),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ===== HEADER =====

                _buildHeader(),

                // ===== STATISTIK =====
                _buildStatistics(),

                // ===== SEARCH + FILTER =====
                _buildSearchBar(),

                // ===== DAFTAR PENGGUNA =====
                _buildUserList(),
              ],
            ),
          ),
        ),
      ),

      // ==========================================================
      // TOMBOL TAMBAH
      // ==========================================================
      floatingActionButton: FloatingActionButton(
        onPressed: showAddUserDialog,
        backgroundColor: darkGreen,
        child: const Icon(Icons.person_add, color: Colors.white),
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Manajemen Pengguna',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: textDark,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Kelola data admin, petugas, dan nasabah',
            style: TextStyle(fontSize: 13, color: textGrey),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // STATISTIK
  // ============================================================

  Widget _buildStatistics() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              title: 'Total',
              value: totalUsers.toString(),
              icon: Icons.people_outline,
              color: darkGreen,
            ),
          ),

          const SizedBox(width: 8),

          Expanded(
            child: _buildStatCard(
              title: 'Admin',
              value: totalAdmin.toString(),
              icon: Icons.admin_panel_settings_outlined,
              color: Color(0xFF23619A),
            ),
          ),

          const SizedBox(width: 8),

          Expanded(
            child: _buildStatCard(
              title: 'Petugas',
              value: totalPetugas.toString(),
              icon: Icons.badge_outlined,
              color: Color(0xFFD88916),
            ),
          ),

          const SizedBox(width: 8),

          Expanded(
            child: _buildStatCard(
              title: 'Nasabah',
              value: totalNasabah.toString(),
              icon: Icons.person_outline,
              color: primaryGreen,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // KARTU STATISTIK
  // ============================================================

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),

          const SizedBox(height: 5),

          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),

          const SizedBox(height: 2),

          Text(title, style: const TextStyle(fontSize: 10, color: textGrey)),
        ],
      ),
    );
  }

  // ============================================================
  // SEARCH + FILTER
  // ============================================================

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        children: [
          // SEARCH
          TextField(
            controller: searchController,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9@.\s]')),
            ],
            decoration: InputDecoration(
              hintText: 'Cari nama, email, atau role...',
              prefixIcon: const Icon(Icons.search, color: textGrey),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        searchController.clear();
                      },
                      icon: const Icon(Icons.clear),
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          const SizedBox(height: 10),

          // FILTER
          Row(
            children: [
              // FILTER ROLE
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: selectedRoleFilter,
                  decoration: InputDecoration(
                    labelText: 'Kategori',
                    prefixIcon: const Icon(
                      Icons.badge_outlined,
                      size: 20,
                      color: darkGreen,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Superadmin',
                      child: Text('Superadmin'),
                    ),
                    DropdownMenuItem(value: 'Semua', child: Text('Semua')),
                    DropdownMenuItem(value: 'Admin', child: Text('Admin')),
                    DropdownMenuItem(value: 'Petugas', child: Text('Petugas')),
                    DropdownMenuItem(value: 'Nasabah', child: Text('Nasabah')),
                  ],
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      selectedRoleFilter = value;
                      currentPage = 1;
                    });
                  },
                ),
              ),

              const SizedBox(width: 8),

              // FILTER STATUS
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: selectedStatusFilter,
                  decoration: InputDecoration(
                    labelText: 'Status Akun',
                    prefixIcon: const Icon(
                      Icons.toggle_on_outlined,
                      size: 20,
                      color: darkGreen,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Semua', child: Text('Semua')),
                    DropdownMenuItem(value: 'Aktif', child: Text('Aktif')),
                    DropdownMenuItem(
                      value: 'Nonaktif',
                      child: Text('Nonaktif'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      selectedStatusFilter = value;
                      currentPage = 1;
                    });
                  },
                ),
              ),
            ],
          ),

          // RESET FILTER
          if (selectedRoleFilter != 'Semua' ||
              selectedStatusFilter != 'Semua' ||
              searchController.text.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () {
                  setState(() {
                    selectedRoleFilter = 'Semua';
                    selectedStatusFilter = 'Semua';
                    searchController.clear();
                    currentPage = 1;
                  });
                },
                icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                label: const Text('Reset Filter'),
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // DAFTAR PENGGUNA
  // ============================================================

  Widget _buildUserList() {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator(color: primaryGreen)),
      );
    }

    if (filteredUsers.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 80),
        child: Column(
          children: [
            Icon(Icons.people_outline, size: 64, color: textGrey),

            SizedBox(height: 16),

            Center(
              child: Text(
                'Data pengguna tidak ditemukan.',
                style: TextStyle(color: textGrey, fontSize: 14),
              ),
            ),
          ],
        ),
      );
    }

    // ==========================================================
    // PERBAIKAN SCROLL
    // ListView.builder dihapus karena sudah berada di dalam
    // SingleChildScrollView pada build().
    // ==========================================================

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        children: [
          // DAFTAR PENGGUNA
          ...paginatedUsers.map((user) {
            return _buildUserCard(user);
          }),

          // NAVIGASI HALAMAN
          if (totalPages > 1) ...[
            const SizedBox(height: 8),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Halaman sebelumnya',
                  onPressed: currentPage > 1
                      ? () {
                          setState(() {
                            currentPage--;
                          });
                        }
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),

                Text(
                  'Halaman $currentPage dari $totalPages',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: textDark,
                  ),
                ),

                IconButton(
                  tooltip: 'Halaman berikutnya',
                  onPressed: currentPage < totalPages
                      ? () {
                          setState(() {
                            currentPage++;
                          });
                        }
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // CARD PENGGUNA
  // ============================================================

  Widget _buildUserCard(Map<String, dynamic> user) {
    final role = user['role']?.toString() ?? '';
    final status = user['status']?.toString() ?? 'Nonaktif';
    final nama = user['nama']?.toString() ?? '-';
    final isActive = status == 'Aktif';
    final isProtected = user['protected'] == true;
    final isCurrentUserSuperadmin = ApiService.currentUserRole == 'superadmin';

    Color roleColor;
    IconData roleIcon;

    switch (role.toLowerCase()) {
      case 'superadmin':
        roleColor = Color(0xFF7C3AED);
        roleIcon = Icons.verified_user_outlined;
        break;

      case 'admin':
        roleColor = Color(0xFF23619A);
        roleIcon = Icons.admin_panel_settings_outlined;
        break;

      case 'petugas':
        roleColor = Color(0xFFD88916);
        roleIcon = Icons.badge_outlined;
        break;

      default:
        roleColor = primaryGreen;
        roleIcon = Icons.person_outline;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Color(0xFF71847F).withOpacity(0.10)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),

        // ICON ROLE
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: roleColor.withOpacity(0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(roleIcon, color: roleColor, size: 21),
            ),

            const SizedBox(width: 11),

            // INFORMASI PENGGUNA
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textDark,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: roleColor.withOpacity(0.09),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      role,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: roleColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 6),

            // STATUS
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
              decoration: BoxDecoration(
                color: isActive
                    ? Color(0xFF298357).withOpacity(0.08)
                    : Color(0xFFB42318).withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.circle,
                    size: 7,
                    color: isActive ? Color(0xFF298357) : Color(0xFFB42318),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    status,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: isActive ? Color(0xFF298357) : Color(0xFFB42318),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 2),

            // MENU AKSI
            if (isProtected)
              if (isCurrentUserSuperadmin)
                IconButton(
                  tooltip: 'Edit Superadmin',
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 34,
                    minHeight: 34,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: () => showEditUserDialog(user),
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: darkGreen,
                    size: 19,
                  ),
                )
              else
                const SizedBox(width: 34)
            else
              PopupMenuButton<String>(
                tooltip: 'Aksi Pengguna',
                padding: EdgeInsets.zero,
                iconSize: 21,
                onSelected: (value) {
                  if (value == 'edit') {
                    showEditUserDialog(user);
                  } else if (value == 'delete') {
                    showDeleteUserDialog(user);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 19),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          size: 19,
                          color: Color(0xFFB42318),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Hapus',
                          style: TextStyle(color: Color(0xFFB42318)),
                        ),
                      ],
                    ),
                  ),
                ],
                icon: const Icon(Icons.more_vert, color: textGrey),
              ),
          ],
        ),
      ),
    );
  }
}
