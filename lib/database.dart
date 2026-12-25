import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show ValueNotifier, defaultTargetPlatform, kIsWeb;
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'models.dart';

/// Konfigurasi awal akun admin. Admin TIDAK bisa dibuat lewat registrasi.
class AppConfig {
  static const adminName = 'Administrator';
  static const adminEmail = 'admin@jadwalku.com';
  static const adminPassword = 'admin123';
}

// Data awal sesuai foto contoh (semester ganjil 2026/2027)
const _seedRows = <List<Object>>[
  ['Manajemen Risiko', 'Rizky Aditya Imran, M.Kom', '1571072407950041', 'A', 3, 'Rabu', '07:30', '10:00', 'B-601', 32],
  ['Pemrograman Mobile', 'AHMAD NASUKHA, S.Hum., M.S.I', '1988072220171009', 'A', 4, 'Rabu', '13:00', '16:20', 'B-601', 32],
  ['Rekayasa Perangkat Lunak', 'Putra Eddi Mujahid, M.Kom', '1502130405890001', 'A', 3, 'Selasa', '15:30', '18:00', 'B-601', 2],
  ['Technopreneurship', 'Sepriano, M.Kom', '1571021009870021', 'A', 3, 'Senin', '13:00', '15:30', 'B-604', 32],
  ['Testing dan Implementasi System', 'Fatima Felawati, S.Kom.,M.Kom', '19930511 202505 2 004', 'A', 3, 'Senin', '15:30', '18:00', 'B-601', 32],
];

typedef Rows = List<Map<String, Object?>>;

/// Penyimpanan untuk WEB (Chrome demo): data tabel disimpan sebagai JSON di browser,
/// sehingga tidak perlu sqlite3.wasm. Android & iOS tetap memakai SQLite.
class WebStore {
  static Map<String, Rows>? _d;
  static const _key = 'jadwalku_web_db_v1';

  static Future<Map<String, Rows>> get data async {
    if (_d != null) return _d!;
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(_key);
    if (raw != null) {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      _d = j.map((k, v) => MapEntry(
          k, (v as List).map((e) => Map<String, Object?>.from(e as Map)).toList()));
    } else {
      _d = _seed();
      await persist();
    }
    for (final t in ['log', 'favorit']) {
      _d!.putIfAbsent(t, () => <Map<String, Object?>>[]);
    }
    return _d!;
  }

  static Future<void> persist() async =>
      (await SharedPreferences.getInstance()).setString(_key, jsonEncode(_d));

  static Map<String, Rows> _seed() {
    final d = <String, Rows>{'users': [], 'periode': [], 'matkul': [], 'dosen': [], 'jadwal': []};
    d['users']!.add({
      'id': 1, 'nama': AppConfig.adminName, 'email': AppConfig.adminEmail,
      'password': hashPw(AppConfig.adminPassword), 'role': 'admin',
    });
    d['periode']!.add({'id': 1, 'semester': 'Ganjil', 'tahun': '2026/2027', 'aktif': 1});
    for (var i = 0; i < _seedRows.length; i++) {
      final r = _seedRows[i];
      final id = i + 1;
      d['matkul']!.add({'id': id, 'nama': r[0]});
      d['dosen']!.add({'id': id, 'nama': r[1], 'nip': r[2]});
      d['jadwal']!.add({
        'id': id, 'periode_id': 1, 'matkul_id': id, 'dosen_id': id,
        'kelas': r[3], 'sks': r[4], 'hari': r[5], 'jam_mulai': r[6], 'jam_selesai': r[7],
        'ruang': r[8], 'peserta': r[9],
      });
    }
    return d;
  }

  static Map<String, Object?>? find(Map<String, Rows> d, String t, Object? id) {
    for (final e in d[t]!) {
      if (e['id'] == id) return e;
    }
    return null;
  }

  static Future<int> insert(String t, Map<String, Object?> v) async {
    final d = await data;
    final ids = d[t]!.map((e) => e['id'] as int);
    final id = (ids.isEmpty ? 0 : ids.reduce((a, b) => a > b ? a : b)) + 1;
    d[t]!.add({...v, 'id': id});
    await persist();
    return id;
  }

  static Future<void> update(String t, int id, Map<String, Object?> v) async {
    final d = await data;
    final r = find(d, t, id);
    if (r != null) r.addAll(v);
    await persist();
  }
}

String hashPw(String s) => sha256.convert(utf8.encode(s)).toString();

class Session {
  static Map<String, Object?>? user;
  static bool get isAdmin => user?['role'] == 'admin';

  static Future<void> start(Map<String, Object?> u) async {
    user = u;
    await (await SharedPreferences.getInstance()).setInt('uid', u['id'] as int);
    await DB.addLog('Login');
    await DB.loadFavs();
  }

  static Future<void> restore() async {
    final id = (await SharedPreferences.getInstance()).getInt('uid');
    user = id == null ? null : await DB.userById(id);
    await DB.loadFavs();
  }

  static Future<void> clear() async {
    await DB.addLog('Logout');
    user = null;
    DB.favs.value = {};
    (await SharedPreferences.getInstance()).remove('uid');
  }
}

class DB {
  static Database? _db;
  static Future<Database> get instance async => _db ??= await _open();

  static Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'jadwalku.db');
    return openDatabase(path, version: 2, onUpgrade: (db, old, v) async {
      if (old < 2) await _v2(db);
    }, onCreate: (db, v) async {
      await db.execute(
          'CREATE TABLE users(id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, email TEXT NOT NULL UNIQUE, password TEXT NOT NULL, role TEXT NOT NULL)');
      await db.execute(
          'CREATE TABLE periode(id INTEGER PRIMARY KEY AUTOINCREMENT, semester TEXT NOT NULL, tahun TEXT NOT NULL, aktif INTEGER NOT NULL DEFAULT 0)');
      await db.execute(
          'CREATE TABLE matkul(id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL UNIQUE)');
      await db.execute(
          'CREATE TABLE dosen(id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, nip TEXT)');
      await db.execute('''CREATE TABLE jadwal(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        periode_id INTEGER NOT NULL, matkul_id INTEGER NOT NULL, dosen_id INTEGER NOT NULL,
        kelas TEXT NOT NULL, sks INTEGER NOT NULL, hari TEXT NOT NULL,
        jam_mulai TEXT NOT NULL, jam_selesai TEXT NOT NULL,
        ruang TEXT NOT NULL, peserta INTEGER NOT NULL)''');

      await db.insert('users', {
        'nama': AppConfig.adminName,
        'email': AppConfig.adminEmail,
        'password': hashPw(AppConfig.adminPassword),
        'role': 'admin',
      });

      final per = await db.insert(
          'periode', {'semester': 'Ganjil', 'tahun': '2026/2027', 'aktif': 1});

      for (final r in _seedRows) {
        final m = await db.insert('matkul', {'nama': r[0]});
        final d = await db.insert('dosen', {'nama': r[1], 'nip': r[2]});
        await db.insert('jadwal', {
          'periode_id': per, 'matkul_id': m, 'dosen_id': d,
          'kelas': r[3], 'sks': r[4], 'hari': r[5],
          'jam_mulai': r[6], 'jam_selesai': r[7],
          'ruang': r[8], 'peserta': r[9],
        });
      }
      await _v2(db);
    });
  }

  /// Migrasi tambahan: data lama tetap utuh.
  static Future<void> _v2(Database db) async {
    await db.execute('ALTER TABLE periode ADD COLUMN arsip INTEGER NOT NULL DEFAULT 0');
    await db.execute('CREATE TABLE log(id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL, aksi TEXT NOT NULL, waktu TEXT NOT NULL, perangkat TEXT NOT NULL)');
    await db.execute('CREATE TABLE favorit(id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL, jadwal_id INTEGER NOT NULL)');
  }

  static void _adminOnly() {
    if (!Session.isAdmin) throw StateError('Hanya admin');
  }

  // ---------- Periode aktif & arsip ----------
  static Future<List<Jadwal>> aktifList() async {
    final a = (await all('periode')).where((e) => e['aktif'] == 1);
    return jadwalList(periodeId: a.isEmpty ? -1 : a.first['id'] as int);
  }

  static Future<void> setArsip(int id, bool arsip) async {
    _adminOnly();
    final p = (await all('periode')).firstWhere((e) => e['id'] == id);
    if (p['aktif'] == 1) return;
    final v = <String, Object?>{'arsip': arsip ? 1 : 0};
    if (kIsWeb) return WebStore.update('periode', id, v);
    await (await instance).update('periode', v, where: 'id=?', whereArgs: [id]);
  }

  // ---------- Riwayat & favorit: selalu dibatasi ke akun yang login ----------
  static Future<List<Map<String, Object?>>> _mine(String t) async {
    final uid = Session.user?['id'];
    if (uid == null) return [];
    if (kIsWeb) return (await WebStore.data)[t]!.where((e) => e['user_id'] == uid).toList();
    return (await instance).query(t, where: 'user_id=?', whereArgs: [uid]);
  }

  static Future<void> _add(String t, Map<String, Object?> v) async {
    if (kIsWeb) {
      await WebStore.insert(t, v);
    } else {
      await (await instance).insert(t, v);
    }
  }

  static Future<void> _del(String t, String col, Object value, int uid) async {
    if (kIsWeb) {
      (await WebStore.data)[t]!.removeWhere((e) => e[col] == value && e['user_id'] == uid);
      await WebStore.persist();
    } else {
      await (await instance).delete(t, where: '$col=? AND user_id=?', whereArgs: [value, uid]);
    }
  }

  static Future<void> addLog(String aksi) async {
    final uid = Session.user?['id'];
    if (uid == null) return;
    var device = kIsWeb ? 'Web' : defaultTargetPlatform.name;
    try {
      final m = (await DeviceInfoPlugin().deviceInfo).data;
      device = kIsWeb
          ? 'Web, ${'${m['browserName']}'.split('.').last} (${m['platform']})'
          : '${m['brand'] ?? ''} ${m['model'] ?? m['computerName'] ?? ''} (${defaultTargetPlatform.name})'.trim();
    } catch (_) {}
    await _add('log', {'user_id': uid, 'aksi': aksi, 'waktu': DateTime.now().toIso8601String(), 'perangkat': device});
  }

  static Future<List<Map<String, Object?>>> myLogs() async =>
      [...await _mine('log')]..sort((a, b) => '${b['waktu']}'.compareTo('${a['waktu']}'));

  static Future<void> clearMyLogs() async {
    final uid = Session.user!['id'] as int;
    await _del('log', 'user_id', uid, uid);
  }

  static final favs = ValueNotifier<Set<int>>({});
  static Future<void> loadFavs() async =>
      favs.value = {for (final r in await _mine('favorit')) r['jadwal_id'] as int};

  static Future<void> toggleFav(int jadwalId) async {
    final uid = Session.user!['id'] as int;
    if (favs.value.contains(jadwalId)) {
      await _del('favorit', 'jadwal_id', jadwalId, uid);
    } else {
      await _add('favorit', {'user_id': uid, 'jadwal_id': jadwalId});
    }
    await loadFavs();
  }

  // ---------- Auth ----------
  static Future<Map<String, Object?>?> login(String email, String pw) async {
    if (kIsWeb) {
      final d = await WebStore.data;
      for (final u in d['users']!) {
        if (u['email'] == email.trim().toLowerCase() && u['password'] == hashPw(pw)) return u;
      }
      return null;
    }
    final d = await instance;
    final r = await d.query('users',
        where: 'email=? AND password=?',
        whereArgs: [email.trim().toLowerCase(), hashPw(pw)]);
    return r.isEmpty ? null : r.first;
  }

  /// Registrasi umum SELALU menjadi mahasiswa.
  static Future<bool> register(String nama, String email, String pw) async {
    if (kIsWeb) {
      final d = await WebStore.data;
      final mail = email.trim().toLowerCase();
      if (d['users']!.any((u) => u['email'] == mail)) return false;
      await WebStore.insert('users', {
        'nama': nama.trim(), 'email': mail, 'password': hashPw(pw), 'role': 'mahasiswa',
      });
      return true;
    }
    final d = await instance;
    try {
      await d.insert('users', {
        'nama': nama.trim(),
        'email': email.trim().toLowerCase(),
        'password': hashPw(pw),
        'role': 'mahasiswa',
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, Object?>?> userById(int id) async {
    if (kIsWeb) return WebStore.find(await WebStore.data, 'users', id);
    final r = await (await instance).query('users', where: 'id=?', whereArgs: [id]);
    return r.isEmpty ? null : r.first;
  }

  // ---------- Jadwal ----------
  static Future<List<Jadwal>> jadwalList({int? periodeId, String? hari, String q = ''}) async {
    if (kIsWeb) {
      final d = await WebStore.data;
      final out = <Map<String, Object?>>[];
      for (final j in d['jadwal']!) {
        if (periodeId != null && j['periode_id'] != periodeId) continue;
        if (hari != null && j['hari'] != hari) continue;
        final m = WebStore.find(d, 'matkul', j['matkul_id'])!;
        final dos = WebStore.find(d, 'dosen', j['dosen_id'])!;
        final per = WebStore.find(d, 'periode', j['periode_id'])!;
        final key = q.trim().toLowerCase();
        if (key.isNotEmpty &&
            !('${m['nama']}'.toLowerCase().contains(key) ||
                '${dos['nama']}'.toLowerCase().contains(key))) continue;
        out.add({
          ...j,
          'matkul': m['nama'], 'dosen': dos['nama'], 'nip': dos['nip'] ?? '',
          'semester': per['semester'], 'tahun': per['tahun'],
        });
      }
      out.sort((a, b) {
        final c = hariList.indexOf(a['hari'] as String).compareTo(hariList.indexOf(b['hari'] as String));
        return c != 0 ? c : (a['jam_mulai'] as String).compareTo(b['jam_mulai'] as String);
      });
      return out.map(Jadwal.fromMap).toList();
    }
    final d = await instance;
    final w = <String>[];
    final a = <Object>[];
    if (periodeId != null) { w.add('j.periode_id=?'); a.add(periodeId); }
    if (hari != null) { w.add('j.hari=?'); a.add(hari); }
    if (q.trim().isNotEmpty) {
      w.add('(m.nama LIKE ? OR d.nama LIKE ?)');
      a.add('%${q.trim()}%');
      a.add('%${q.trim()}%');
    }
    final rows = await d.rawQuery('''
      SELECT j.*, m.nama AS matkul, d.nama AS dosen, d.nip AS nip,
             p.semester AS semester, p.tahun AS tahun
      FROM jadwal j
      JOIN matkul m ON m.id=j.matkul_id
      JOIN dosen d ON d.id=j.dosen_id
      JOIN periode p ON p.id=j.periode_id
      ${w.isEmpty ? '' : 'WHERE ${w.join(' AND ')}'}
      ORDER BY CASE j.hari WHEN 'Senin' THEN 1 WHEN 'Selasa' THEN 2 WHEN 'Rabu' THEN 3
        WHEN 'Kamis' THEN 4 WHEN 'Jumat' THEN 5 ELSE 6 END, j.jam_mulai
    ''', a);
    return rows.map(Jadwal.fromMap).toList();
  }

  // ---------- CRUD umum (jadwal, matkul, dosen, periode) ----------
  static Future<List<Map<String, Object?>>> all(String table) async {
    if (kIsWeb) {
      final rows = [...(await WebStore.data)[table]!];
      rows.sort((a, b) => table == 'periode'
          ? '${b['tahun']}${a['semester']}'.compareTo('${a['tahun']}${b['semester']}')
          : '${a['nama']}'.toLowerCase().compareTo('${b['nama']}'.toLowerCase()));
      return rows;
    }
    return (await instance).query(table, orderBy: table == 'periode' ? 'tahun DESC, semester' : 'nama');
  }

  static Future<int> save(String table, Map<String, Object?> v, [int? id]) async {
    _adminOnly();
    if (kIsWeb) {
      if (id == null) return WebStore.insert(table, v);
      await WebStore.update(table, id, v);
      return id;
    }
    final d = await instance;
    if (id == null) return d.insert(table, v);
    return d.update(table, v, where: 'id=?', whereArgs: [id]);
  }

  /// false = tidak bisa dihapus karena masih dipakai jadwal.
  static Future<bool> remove(String table, int id) async {
    _adminOnly();
    // Favorit dari jadwal yang dihapus ikut dibersihkan (ID web bisa terpakai ulang).
    if (table == 'jadwal') {
      if (kIsWeb) {
        (await WebStore.data)['favorit']!.removeWhere((e) => e['jadwal_id'] == id);
      } else {
        await (await instance).delete('favorit', where: 'jadwal_id=?', whereArgs: [id]);
      }
      favs.value = {...favs.value.where((e) => e != id)};
    }
    if (kIsWeb) {
      final d = await WebStore.data;
      const fk = {'matkul': 'matkul_id', 'dosen': 'dosen_id', 'periode': 'periode_id'};
      final col = fk[table];
      if (col != null && d['jadwal']!.any((j) => j[col] == id)) return false;
      d[table]!.removeWhere((e) => e['id'] == id);
      await WebStore.persist();
      return true;
    }
    final d = await instance;
    const fk = {'matkul': 'matkul_id', 'dosen': 'dosen_id', 'periode': 'periode_id'};
    final col = fk[table];
    if (col != null) {
      final c = Sqflite.firstIntValue(
              await d.rawQuery('SELECT COUNT(*) FROM jadwal WHERE $col=?', [id])) ?? 0;
      if (c > 0) return false;
    }
    await d.delete(table, where: 'id=?', whereArgs: [id]);
    return true;
  }

  static Future<void> setAktif(int id) async {
    _adminOnly();
    if (kIsWeb) {
      final d = await WebStore.data;
      for (final p in d['periode']!) {
        p['aktif'] = p['id'] == id ? 1 : 0;
        if (p['id'] == id) p['arsip'] = 0;
      }
      await WebStore.persist();
      return;
    }
    final d = await instance;
    await d.update('periode', {'aktif': 0});
    await d.update('periode', {'aktif': 1, 'arsip': 0}, where: 'id=?', whereArgs: [id]);
  }

  static Future<int> count(String table) async {
    if (kIsWeb) return (await WebStore.data)[table]!.length;
    return Sqflite.firstIntValue(await (await instance).rawQuery('SELECT COUNT(*) FROM $table')) ?? 0;
  }
}
