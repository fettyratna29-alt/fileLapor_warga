class UserModel {
  final int id;
  final String nik;
  final String nama;
  final String email;
  final String noTelepon;
  final String role;

  UserModel({
    required this.id,
    required this.nik,
    required this.nama,
    required this.email,
    required this.noTelepon,
    required this.role,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      nik: json['nik']?.toString() ?? '',
      nama: json['nama']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      noTelepon: json['no_telepon']?.toString() ?? json['no_telp']?.toString() ?? '',
      role: json['role']?.toString() ?? 'warga',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nik': nik,
      'nama': nama,
      'email': email,
      'no_telepon': noTelepon,
      'role': role,
    };
  }
}
