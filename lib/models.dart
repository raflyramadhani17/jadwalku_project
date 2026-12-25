const hariList = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];

class Jadwal {
  final int id, periodeId, matkulId, dosenId, sks, peserta;
  final String kelas, hari, jamMulai, jamSelesai, ruang;
  final String matkul, dosen, nip, semester, tahun;

  Jadwal({
    required this.id,
    required this.periodeId,
    required this.matkulId,
    required this.dosenId,
    required this.sks,
    required this.peserta,
    required this.kelas,
    required this.hari,
    required this.jamMulai,
    required this.jamSelesai,
    required this.ruang,
    required this.matkul,
    required this.dosen,
    required this.nip,
    required this.semester,
    required this.tahun,
  });

  factory Jadwal.fromMap(Map<String, Object?> m) => Jadwal(
        id: m['id'] as int,
        periodeId: m['periode_id'] as int,
        matkulId: m['matkul_id'] as int,
        dosenId: m['dosen_id'] as int,
        sks: m['sks'] as int,
        peserta: m['peserta'] as int,
        kelas: m['kelas'] as String,
        hari: m['hari'] as String,
        jamMulai: m['jam_mulai'] as String,
        jamSelesai: m['jam_selesai'] as String,
        ruang: m['ruang'] as String,
        matkul: m['matkul'] as String,
        dosen: m['dosen'] as String,
        nip: (m['nip'] ?? '') as String,
        semester: m['semester'] as String,
        tahun: m['tahun'] as String,
      );

  String get jam => '$jamMulai-$jamSelesai';
  String get jadwalText => '$hari $jam\nR: $ruang';
  String get dosenText => nip.isEmpty ? dosen : '$dosen\n($nip)';
}
