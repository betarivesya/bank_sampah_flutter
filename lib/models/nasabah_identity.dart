/// The authenticated Nasabah profile ID, distinct from `users.id`.
class NasabahIdentity {
  final String idNasabah;

  const NasabahIdentity({required this.idNasabah});

  factory NasabahIdentity.fromLoginJson(Map<String, dynamic> json) {
    final rawId = json['id_pengguna_nasabah'] ?? json['id_nasabah'];

    return NasabahIdentity(idNasabah: rawId?.toString().trim() ?? '');
  }
}
