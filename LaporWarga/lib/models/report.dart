class ReportModel {
  final int id;
  final int userId;
  final int categoryId;
  final String judul;
  final String isiLaporan;
  final String? foto;
  final String status;
  final String? catatanAdmin;
  final String tanggalKejadian;
  final String createdAt;
  final String? namaPelapor;
  final String? nikPelapor;
  final String? telpPelapor;
  final String? namaKategori;

  ReportModel({
    required this.id,
    required this.userId,
    required this.categoryId,
    required this.judul,
    required this.isiLaporan,
    this.foto,
    required this.status,
    this.catatanAdmin,
    required this.tanggalKejadian,
    required this.createdAt,
    this.namaPelapor,
    this.nikPelapor,
    this.telpPelapor,
    this.namaKategori,
  });

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    return ReportModel(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      userId: json['user_id'] is int ? json['user_id'] : int.parse(json['user_id'].toString()),
      categoryId: json['category_id'] is int ? json['category_id'] : int.parse(json['category_id'].toString()),
      judul: json['judul']?.toString() ?? '',
      isiLaporan: json['isi_laporan']?.toString() ?? '',
      foto: json['foto']?.toString(),
      status: json['status']?.toString() ?? 'pending',
      catatanAdmin: json['catatan_admin']?.toString(),
      tanggalKejadian: json['tanggal_kejadian']?.toString() ?? '',
      createdAt: json['created_at']?.toString() ?? '',
      namaPelapor: json['nama_pelapor']?.toString(),
      nikPelapor: json['nik_pelapor']?.toString(),
      telpPelapor: json['telp_pelapor']?.toString(),
      namaKategori: json['nama_kategori']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'category_id': categoryId,
      'judul': judul,
      'isi_laporan': isiLaporan,
      'foto': foto,
      'status': status,
      'catatan_admin': catatanAdmin,
      'tanggal_kejadian': tanggalKejadian,
      'created_at': createdAt,
      'nama_pelapor': namaPelapor,
      'nik_pelapor': nikPelapor,
      'telp_pelapor': telpPelapor,
      'nama_kategori': namaKategori,
    };
  }
}
