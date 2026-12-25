import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'database.dart';
import 'main.dart';
import 'models.dart';
import 'pages/manage.dart';
import 'pages/schedule.dart';
import 'ui.dart';

void _push(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

Widget _page(String title, Widget body, [List<Widget>? actions]) => Scaffold(
    appBar: AppBar(title: Text(title), actions: actions),
    body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 700), child: body)));

Widget _item(BuildContext c, Jadwal j) => TimelineItem(j: j, onTap: () => _push(c, JadwalDetail(j: j)));

/// Menu fitur pribadi + pengaturan tema (di halaman Profil).
class ProfileMenu extends StatelessWidget {
  const ProfileMenu({super.key});
  @override
  Widget build(BuildContext context) {
    Widget tile(IconData i, String t, Widget page) => ListTile(
        leading: Icon(i, color: violet), title: Text(t), trailing: const Icon(Icons.chevron_right), onTap: () => _push(context, page));
    return Glass(
      padding: const EdgeInsets.all(6),
      child: Column(children: [
        SwitchListTile(
          secondary: const Icon(Icons.dark_mode_rounded, color: violet),
          title: const Text('Mode gelap'),
          value: isDark,
          onChanged: setDark,
        ),
        tile(Icons.star_rounded, 'Jadwal favorit', const FavoritePage()),
        tile(Icons.qr_code_rounded, 'QR jadwal', const QrPage()),
        tile(Icons.inventory_2_rounded, 'Arsip semester', const ArchivePage()),
        tile(Icons.history_rounded, 'Riwayat login', const HistoryPage()),
      ]),
    );
  }
}

class FavStar extends StatelessWidget {
  final int id;
  const FavStar(this.id, {super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Set<int>>(
        valueListenable: DB.favs,
        builder: (_, f, __) => IconButton(
          tooltip: f.contains(id) ? 'Hapus dari favorit' : 'Tambah ke favorit',
          icon: AnimatedSwitcher(
            duration: motion(context, 250),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Icon(f.contains(id) ? Icons.star_rounded : Icons.star_border_rounded, key: ValueKey(f.contains(id)), color: gold),
          ),
          onPressed: () => DB.toggleFav(id),
        ),
      );
}

/// Kuliah berikutnya hari ini, hitung mundur diperbarui tiap detik.
class NextClass extends StatefulWidget {
  final List<Jadwal> list;
  const NextClass({super.key, required this.list});
  @override
  State<NextClass> createState() => _NextClassState();
}

class _NextClassState extends State<NextClass> {
  late final Timer t;
  @override
  void initState() {
    super.initState();
    t = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    t.cancel();
    super.dispose();
  }

  DateTime _start(Jadwal j, DateTime n) {
    final p = j.jamMulai.split(':');
    return DateTime(n.year, n.month, n.day, int.parse(p[0]), int.parse(p[1]));
  }

  @override
  Widget build(BuildContext context) {
    final n = DateTime.now();
    final next = widget.list
        .where((j) => n.weekday <= 6 && j.hari == hariList[n.weekday - 1] && _start(j, n).isAfter(n))
        .toList()
      ..sort((a, b) => a.jamMulai.compareTo(b.jamMulai));
    if (next.isEmpty) {
      return const Glass(child: Row(children: [Icon3D(Icons.check_circle_rounded), SizedBox(width: 14), Expanded(child: Text('Tidak ada jadwal kuliah lagi hari ini'))]));
    }
    final j = next.first;
    final d = _start(j, n).difference(n);
    String two(int v) => v.toString().padLeft(2, '0');
    return Glass(
      onTap: () => _push(context, JadwalDetail(j: j)),
      child: Row(children: [
        const Icon3D(Icons.alarm_rounded),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Kuliah berikutnya'),
            Text(j.matkul, style: heading(17)),
            Text(j.dosen),
            Text('${j.jam}, ruang ${j.ruang}'),
            Text('Mulai dalam ${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}', style: heading(15, color: violet)),
          ]),
        ),
      ]),
    );
  }
}

class FavoritePage extends StatefulWidget {
  const FavoritePage({super.key});
  @override
  State<FavoritePage> createState() => _FavoritePageState();
}

class _FavoritePageState extends State<FavoritePage> {
  List<Jadwal> data = [];
  String q = '';
  String? hari;
  @override
  void initState() {
    super.initState();
    DB.aktifList().then((v) {
      if (mounted) setState(() => data = v);
    });
  }

  @override
  Widget build(BuildContext context) => _page(
      'Jadwal favorit',
      ValueListenableBuilder<Set<int>>(
        valueListenable: DB.favs,
        builder: (_, favs, __) {
          final list = data.where((j) => favs.contains(j.id) && (hari == null || j.hari == hari) && '${j.matkul} ${j.dosen}'.toLowerCase().contains(q.toLowerCase()));
          return ListView(padding: const EdgeInsets.all(16), children: [
            TextField(decoration: const InputDecoration(hintText: 'Cari favorit...', prefixIcon: Icon(Icons.search)), onChanged: (v) => setState(() => q = v)),
            const SizedBox(height: 10),
            Wrap(spacing: 6, children: [
              for (final h in [null, ...hariList])
                ChoiceChip(label: Text(h ?? 'Semua'), selected: hari == h, onSelected: (_) => setState(() => hari = h)),
            ]),
            const SizedBox(height: 14),
            if (list.isEmpty) const Text('Belum ada favorit yang cocok. Tekan ikon bintang pada jadwal.'),
            for (final j in list) _item(context, j),
          ]);
        },
      ));
}

/// Isi QR lengkap (bukan hanya ID) agar bisa dibaca di perangkat lain.
String qrData(Jadwal j) => jsonEncode({
      'app': 'jadwalku',
      'Mata kuliah': j.matkul,
      'Dosen': j.dosen,
      'Hari': j.hari,
      'Jam': j.jam,
      'Ruang': j.ruang,
      'Kelas': j.kelas,
      'Semester': '${j.semester} ${j.tahun}',
    });

class QrPage extends StatefulWidget {
  final Jadwal? initial;
  const QrPage({super.key, this.initial});
  @override
  State<QrPage> createState() => _QrPageState();
}

class _QrPageState extends State<QrPage> {
  List<Jadwal> data = [];
  Jadwal? sel;
  @override
  void initState() {
    super.initState();
    sel = widget.initial;
    DB.aktifList().then((v) {
      if (!mounted) return;
      setState(() {
        data = v;
        // Jadwal arsip yang dibuka dari detail tetap ditampilkan.
        if (sel != null && !v.any((j) => j.id == sel!.id)) data = [sel!, ...v];
        if (data.isNotEmpty) sel = data.firstWhere((j) => j.id == sel?.id, orElse: () => data.first);
      });
    });
  }

  Future<void> _share(Jadwal j) async {
    final doc = pw.Document();
    doc.addPage(pw.Page(
        build: (_) => pw.Center(
                child: pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
              pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: qrData(j), width: 260, height: 260),
              pw.SizedBox(height: 16),
              pw.Text('${j.matkul} - ${j.hari} ${j.jam} - ${j.ruang}'),
            ]))));
    await Printing.sharePdf(bytes: await doc.save(), filename: 'qr_jadwal_${j.id}.pdf');
  }

  @override
  Widget build(BuildContext context) => _page(
        'QR jadwal',
        ListView(padding: const EdgeInsets.all(20), children: [
          if (data.isEmpty) const Text('Belum ada jadwal pada semester aktif.'),
          if (sel != null) ...[
            DropdownButtonFormField<int>(
              value: data.any((j) => j.id == sel!.id) ? sel!.id : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Pilih jadwal'),
              items: [for (final j in data) DropdownMenuItem(value: j.id, child: Text('${j.matkul} (${j.hari})', overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() => sel = data.firstWhere((j) => j.id == v)),
            ),
            const SizedBox(height: 20),
            // Latar putih tetap agar mudah dipindai pada mode gelap.
            Center(child: Container(color: Colors.white, padding: const EdgeInsets.all(12), child: QrImageView(data: qrData(sel!), size: 240))),
            const SizedBox(height: 20),
            FilledButton.icon(onPressed: () => _share(sel!), icon: const Icon(Icons.share), label: const Text('Bagikan / simpan (PDF)')),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: () => _push(context, const ScanPage()), icon: const Icon(Icons.qr_code_scanner), label: const Text('Pindai QR')),
        ]),
      );
}

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  Map<String, dynamic>? result;
  String? error;

  void _detect(BarcodeCapture c) {
    if (result != null || c.barcodes.isEmpty) return;
    try {
      final m = jsonDecode(c.barcodes.first.rawValue!) as Map<String, dynamic>;
      if (m['app'] != 'jadwalku' || m['Mata kuliah'] == null) throw const FormatException();
      setState(() => result = m);
    } catch (_) {
      if (error == null) setState(() => error = 'QR ini bukan jadwal JadwalKu');
    }
  }

  @override
  Widget build(BuildContext context) => _page(
        'Pindai QR',
        result == null
            ? Column(children: [
                Expanded(child: MobileScanner(onDetect: _detect)),
                Padding(padding: const EdgeInsets.all(16), child: Text(error ?? 'Arahkan kamera ke QR jadwal. Izinkan akses kamera.')),
              ])
            : ListView(padding: const EdgeInsets.all(16), children: [
                for (final e in result!.entries.where((e) => e.key != 'app'))
                  ListTile(title: Text(e.key), subtitle: Text('${e.value}', style: heading(16))),
                FilledButton(onPressed: () => setState(() => result = error = null), child: const Text('Pindai lagi')),
              ]),
      );
}

class ArchivePage extends StatefulWidget {
  const ArchivePage({super.key});
  @override
  State<ArchivePage> createState() => _ArchivePageState();
}

class _ArchivePageState extends State<ArchivePage> {
  List<Map<String, Object?>> periodes = [];
  List<Jadwal> data = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    periodes = await DB.all('periode');
    data = await DB.jadwalList();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final admin = Session.isAdmin;
    // Admin juga melihat semester nonaktif yang bisa diarsipkan.
    final list = periodes.where((p) => p['arsip'] == 1 || (admin && p['aktif'] != 1)).toList();
    return _page(
      'Arsip semester',
      ListView(padding: const EdgeInsets.all(16), children: [
        if (list.isEmpty)
          Text(admin ? 'Belum ada semester untuk diarsipkan. Buat semester baru lalu jadikan aktif.' : 'Belum ada arsip.'),
        for (final p in list)
          Card(
            key: ValueKey(p['id']),
            child: ExpansionTile(
              leading: Icon(p['arsip'] == 1 ? Icons.inventory_2_rounded : Icons.event_note, color: violet),
              title: Text('Semester ${p['semester']} ${p['tahun']}'),
              subtitle: Text('${data.where((j) => j.periodeId == p['id']).length} jadwal, ${p['arsip'] == 1 ? 'diarsipkan' : 'belum diarsipkan'}'),
              childrenPadding: const EdgeInsets.all(12),
              children: [
                for (final j in data.where((j) => j.periodeId == p['id'])) _item(context, j),
                if (admin)
                  TextButton.icon(
                    icon: Icon(p['arsip'] == 1 ? Icons.unarchive : Icons.archive),
                    label: Text(p['arsip'] == 1 ? 'Pulihkan' : 'Arsipkan'),
                    onPressed: () async {
                      await DB.setArsip(p['id'] as int, p['arsip'] != 1);
                      _load();
                    },
                  ),
              ],
            ),
          ),
      ]),
      [
        if (admin)
          IconButton(
            tooltip: 'Buat / ubah semester',
            icon: const Icon(Icons.edit_calendar),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => _page('Kelola semester',
                  const ManageList(table: 'periode', fields: [['semester', 'Semester (Ganjil/Genap)'], ['tahun', 'Tahun Akademik (2026/2027)']]))));
              _load();
            },
          ),
      ],
    );
  }
}

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<Map<String, Object?>> rows = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    rows = await DB.myLogs();
    if (mounted) setState(() {});
  }

  Future<void> _clear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(title: const Text('Hapus semua riwayat?'), content: const Text('Riwayat akun ini akan dihapus permanen.'), actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
      ]),
    );
    if (ok != true) return;
    await DB.clearMyLogs();
    _load();
  }

  @override
  Widget build(BuildContext context) => _page(
        'Riwayat login',
        ListView(padding: const EdgeInsets.all(16), children: [
          if (rows.isEmpty) const Text('Belum ada riwayat.'),
          for (final r in rows)
            Card(
              child: ListTile(
                leading: Icon(r['aksi'] == 'Login' ? Icons.login : Icons.logout, color: violet),
                title: Text('${r['aksi']} berhasil'),
                subtitle: Text('${'${r['waktu']}'.substring(0, 19).replaceFirst('T', '  ')}\n${r['perangkat']}'),
              ),
            ),
        ]),
        [IconButton(tooltip: 'Hapus riwayat', icon: const Icon(Icons.delete_outline), onPressed: rows.isEmpty ? null : _clear)],
      );
}
