import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../database.dart';
import '../features.dart';
import '../main.dart';
import '../models.dart';
import '../ui.dart';
import 'auth.dart';

/// Tabel Jadwal Kuliah. admin=true menambah kolom Aksi (edit/hapus) dan tombol tambah.
class ScheduleView extends StatefulWidget {
  final bool admin, active;
  const ScheduleView({super.key, required this.admin, this.active = true});
  @override
  State<ScheduleView> createState() => _ScheduleViewState();
}

class _ScheduleViewState extends State<ScheduleView> {
  List<Map<String, Object?>> periodes = [];
  List<Jadwal> data = [];
  int? periodeId;
  String? hari;
  String q = '';
  bool table = false, loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void didUpdateWidget(ScheduleView old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _init();
  }

  Future<List<Map<String, Object?>>> _periodes() async =>
      (await DB.all('periode')).where((e) => e['arsip'] != 1).toList();

  Future<void> _init() async {
    periodes = await _periodes();
    if (!periodes.any((e) => e['id'] == periodeId)) {
      final aktif = periodes.where((e) => e['aktif'] == 1);
      periodeId = aktif.isNotEmpty
          ? aktif.first['id'] as int
          : (periodes.isNotEmpty ? periodes.first['id'] as int : null);
    }
    await _load();
  }

  Future<void> _load() async {
    data = await DB.jadwalList(periodeId: periodeId ?? -1, hari: hari, q: q);
    loading = false;
    if (mounted) setState(() {});
  }

  String get _label {
    final p = periodes.where((e) => e['id'] == periodeId);
    return p.isEmpty ? '' : 'Semester ${p.first['semester']} ${p.first['tahun']}';
  }

  Future<void> _form([Jadwal? j]) async {
    final ok = await Navigator.push(
        context, MaterialPageRoute(builder: (_) => JadwalForm(item: j)));
    if (ok == true) {
      periodes = await _periodes();
      _load();
    }
  }

  Future<void> _delete(Jadwal j) async {
    final y = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus jadwal?'),
        content: Text('${j.matkul} kelas ${j.kelas} akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (y == true) {
      await DB.remove('jadwal', j.id);
      _load();
    }
  }

  Widget _timeline() => ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 90), children: [
        for (var i = 0; i < data.length; i++) ...[
          if (i == 0 || data[i - 1].hari != data[i].hari)
            Padding(padding: const EdgeInsets.fromLTRB(0, 8, 0, 10), child: Text(data[i].hari, style: heading(18))),
          TimelineItem(
            j: data[i],
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => JadwalDetail(j: data[i]))),
            actions: widget.admin
                ? Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit, color: violet), onPressed: () => _form(data[i])),
                    IconButton(tooltip: 'Hapus', icon: const Icon(Icons.delete, color: Colors.redAccent), onPressed: () => _delete(data[i])),
                  ])
                : null,
          ),
        ],
      ]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Kuliah'),
        actions: [
          IconButton(
            tooltip: table ? 'Tampilan timeline' : 'Tampilan tabel',
            icon: Icon(table ? Icons.view_timeline_rounded : Icons.table_chart_rounded, color: violet),
            onPressed: () => setState(() => table = !table),
          ),
          IconButton(
            tooltip: 'Cetak / Ekspor PDF',
            icon: const Icon(Icons.picture_as_pdf, color: violet),
            onPressed: () => data.isEmpty
                ? snack(context, 'Tidak ada data untuk dicetak')
                : exportPdf(data, _label),
          ),
        ],
      ),
      floatingActionButton: widget.admin
          ? FloatingActionButton.extended(
              backgroundColor: gold,
              foregroundColor: purpleDark,
              onPressed: () => _form(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah'),
            )
          : null,
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Column(children: [
            TextField(
              decoration: const InputDecoration(
                  hintText: 'Cari mata kuliah atau dosen...',
                  prefixIcon: Icon(Icons.search)),
              onChanged: (v) {
                q = v;
                _load();
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              value: periodeId,
              decoration: const InputDecoration(
                  labelText: 'Semester & Tahun Akademik',
                  prefixIcon: Icon(Icons.event_note)),
              items: periodes
                  .map((e) => DropdownMenuItem(
                      value: e['id'] as int,
                      child: Text('Semester ${e['semester']} ${e['tahun']}')))
                  .toList(),
              onChanged: (v) {
                periodeId = v;
                _load();
              },
            ),
          ]),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [null, ...hariList]
                .map((h) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(h ?? 'Semua'),
                        selected: hari == h,
                        selectedColor: purple,
                        labelStyle: TextStyle(color: hari == h ? Colors.white : null),
                        onSelected: (_) {
                          hari = h;
                          _load();
                        },
                      ),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: loading
              ? const Skeleton()
              : data.isEmpty
              ? const Center(child: Text('Jadwal tidak ditemukan', style: TextStyle(color: muted)))
              : !table
                  ? _timeline()
                  : LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 90),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minWidth: box.maxWidth),
                        child: DataTable(
                          headingRowColor: const WidgetStatePropertyAll(purpleDark),
                          headingTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                          dataRowMinHeight: 64,
                          dataRowMaxHeight: 84,
                          columnSpacing: 18,
                          columns: [
                            const DataColumn(label: Text('No.')),
                            const DataColumn(label: Text('Nama Mata Kuliah')),
                            const DataColumn(label: Text('Kelas')),
                            const DataColumn(label: Text('SKS')),
                            const DataColumn(label: Text('Jadwal Kuliah')),
                            const DataColumn(label: Text('Dosen Pengampu')),
                            const DataColumn(label: Text('Peserta')),
                            if (widget.admin) const DataColumn(label: Text('Aksi')),
                          ],
                          rows: [
                            for (var i = 0; i < data.length; i++)
                              DataRow(
                                color: WidgetStatePropertyAll(i.isOdd ? purpleSoft : Colors.transparent),
                                onSelectChanged: (_) => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => JadwalDetail(j: data[i]))),
                                cells: [
                                  DataCell(Text('${i + 1}')),
                                  DataCell(SizedBox(
                                      width: 150,
                                      child: Text(data[i].matkul,
                                          style: const TextStyle(
                                              color: violet, decoration: TextDecoration.underline)))),
                                  DataCell(Text(data[i].kelas)),
                                  DataCell(Text('${data[i].sks}')),
                                  DataCell(Text(data[i].jadwalText)),
                                  DataCell(SizedBox(width: 170, child: Text(data[i].dosenText))),
                                  DataCell(Text('${data[i].peserta}')),
                                  if (widget.admin)
                                    DataCell(Row(children: [
                                      IconButton(
                                          icon: const Icon(Icons.edit, color: violet),
                                          onPressed: () => _form(data[i])),
                                      IconButton(
                                          icon: const Icon(Icons.delete, color: Colors.redAccent),
                                          onPressed: () => _delete(data[i])),
                                    ])),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ]),
    );
  }
}

class JadwalDetail extends StatelessWidget {
  final Jadwal j;
  const JadwalDetail({super.key, required this.j});

  Widget _row(IconData ic, String t, String v) => ListTile(
        leading: CircleAvatar(backgroundColor: purpleSoft, child: Icon(ic, color: violet)),
        title: Text(t, style: const TextStyle(fontSize: 12, color: muted)),
        subtitle: Text(v, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Mata Kuliah'), actions: [
        FavStar(j.id),
        IconButton(
            tooltip: 'QR Code',
            icon: const Icon(Icons.qr_code_rounded),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => QrPage(initial: j)))),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(colors: [purple, purpleDark]),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(4)),
            ),
            Text(j.matkul,
                style: heading(22, color: Colors.white)),
            const SizedBox(height: 6),
            Text('Kelas ${j.kelas} • ${j.sks} SKS',
                style: const TextStyle(color: Colors.white70)),
            Text('Semester ${j.semester} ${j.tahun}',
                style: const TextStyle(color: Colors.white70)),
          ]),
        ),
        const SizedBox(height: 10),
        _row(Icons.calendar_today, 'Hari', j.hari),
        _row(Icons.access_time, 'Jam', j.jam),
        _row(Icons.meeting_room, 'Ruangan', j.ruang),
        _row(Icons.person, 'Dosen Pengampu', j.dosen),
        _row(Icons.badge, 'NIP', j.nip.isEmpty ? '-' : j.nip),
        _row(Icons.groups, 'Jumlah Peserta', '${j.peserta} mahasiswa'),
      ]),
    );
  }
}

/// Form Tambah Jadwal (item == null) dan Form Edit Jadwal (item != null).
class JadwalForm extends StatefulWidget {
  final Jadwal? item;
  const JadwalForm({super.key, this.item});
  @override
  State<JadwalForm> createState() => _JadwalFormState();
}

class _JadwalFormState extends State<JadwalForm> {
  final _k = GlobalKey<FormState>();
  List<Map<String, Object?>> periodes = [], matkuls = [], dosens = [];
  int? periodeId, matkulId, dosenId;
  String hari = 'Senin', mulai = '07:30', selesai = '10:00';
  late final kelas = TextEditingController(text: widget.item?.kelas ?? 'A');
  late final sks = TextEditingController(text: '${widget.item?.sks ?? 3}');
  late final ruang = TextEditingController(text: widget.item?.ruang ?? '');
  late final peserta = TextEditingController(text: '${widget.item?.peserta ?? 30}');

  @override
  void initState() {
    super.initState();
    final it = widget.item;
    if (it != null) {
      periodeId = it.periodeId;
      matkulId = it.matkulId;
      dosenId = it.dosenId;
      hari = it.hari;
      mulai = it.jamMulai;
      selesai = it.jamSelesai;
    }
    _load();
  }

  Future<void> _load() async {
    periodes = await DB.all('periode');
    periodes = periodes.where((e) => e['arsip'] != 1 || e['id'] == periodeId).toList();
    matkuls = await DB.all('matkul');
    dosens = await DB.all('dosen');
    if (periodeId == null && periodes.isNotEmpty) {
      final a = periodes.where((e) => e['aktif'] == 1);
      periodeId = (a.isNotEmpty ? a.first : periodes.first)['id'] as int;
    }
    if (mounted) setState(() {});
  }

  Future<void> _pick(bool start) async {
    final cur = (start ? mulai : selesai).split(':');
    final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: int.parse(cur[0]), minute: int.parse(cur[1])));
    if (t == null) return;
    final s = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    setState(() => start ? mulai = s : selesai = s);
  }

  Future<void> _save() async {
    if (!_k.currentState!.validate()) return;
    if (selesai.compareTo(mulai) <= 0) return snack(context, 'Jam selesai harus setelah jam mulai');
    await DB.save('jadwal', {
      'periode_id': periodeId,
      'matkul_id': matkulId,
      'dosen_id': dosenId,
      'kelas': kelas.text.trim(),
      'sks': int.parse(sks.text),
      'hari': hari,
      'jam_mulai': mulai,
      'jam_selesai': selesai,
      'ruang': ruang.text.trim(),
      'peserta': int.parse(peserta.text),
    }, widget.item?.id);
    if (mounted) Navigator.pop(context, true);
  }

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;
  String? _num(String? v) => int.tryParse(v ?? '') == null ? 'Harus angka' : null;

  @override
  Widget build(BuildContext context) {
    final edit = widget.item != null;
    return Scaffold(
      appBar: AppBar(title: Text(edit ? 'Edit Jadwal' : 'Tambah Jadwal')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _k,
          child: Column(children: [
            DropdownButtonFormField<int>(
              value: periodeId,
              decoration: const InputDecoration(labelText: 'Semester & Tahun Akademik'),
              items: periodes
                  .map((e) => DropdownMenuItem(
                      value: e['id'] as int, child: Text('Semester ${e['semester']} ${e['tahun']}')))
                  .toList(),
              onChanged: (v) => periodeId = v,
              validator: (v) => v == null ? 'Tambahkan semester di menu Kelola' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: matkulId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Mata Kuliah'),
              items: matkuls
                  .map((e) => DropdownMenuItem(value: e['id'] as int, child: Text('${e['nama']}')))
                  .toList(),
              onChanged: (v) => matkulId = v,
              validator: (v) => v == null ? 'Pilih mata kuliah (atau tambah di Kelola)' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: dosenId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Dosen Pengampu'),
              items: dosens
                  .map((e) => DropdownMenuItem(value: e['id'] as int, child: Text('${e['nama']}', overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (v) => dosenId = v,
              validator: (v) => v == null ? 'Pilih dosen (atau tambah di Kelola)' : null,
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextFormField(
                    controller: kelas,
                    decoration: const InputDecoration(labelText: 'Kelas'),
                    validator: _req),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                    controller: sks,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'SKS'),
                    validator: _num),
              ),
            ]),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: hari,
              decoration: const InputDecoration(labelText: 'Hari'),
              items: hariList.map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(),
              onChanged: (v) => hari = v!,
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                    onPressed: () => _pick(true),
                    icon: const Icon(Icons.access_time),
                    label: Text('Mulai $mulai')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                    onPressed: () => _pick(false),
                    icon: const Icon(Icons.access_time_filled),
                    label: Text('Selesai $selesai')),
              ),
            ]),
            const SizedBox(height: 12),
            TextFormField(
                controller: ruang,
                decoration: const InputDecoration(labelText: 'Ruang (mis. B-601)'),
                validator: _req),
            const SizedBox(height: 12),
            TextFormField(
                controller: peserta,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Jumlah Peserta'),
                validator: _num),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: Text(edit ? 'Simpan Perubahan' : 'Simpan Jadwal')),
          ]),
        ),
      ),
    );
  }
}

Future<void> exportPdf(List<Jadwal> data, String label) async {
  final doc = pw.Document();
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4.landscape,
    margin: const pw.EdgeInsets.all(28),
    build: (c) => [
      pw.Text('Jadwal Kuliah $label',
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 12),
      pw.TableHelper.fromTextArray(
        headers: ['No.', 'Nama Mata Kuliah', 'Kelas', 'SKS', 'Jadwal Kuliah', 'Dosen Pengampu', 'Peserta'],
        data: [
          for (var i = 0; i < data.length; i++)
            [
              '${i + 1}',
              data[i].matkul,
              data[i].kelas,
              '${data[i].sks}',
              data[i].jadwalText,
              data[i].dosenText,
              '${data[i].peserta}',
            ]
        ],
        headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
        headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF2E1A6E)),
        cellStyle: const pw.TextStyle(fontSize: 10),
        cellAlignment: pw.Alignment.centerLeft,
      ),
    ],
  ));
  await Printing.layoutPdf(onLayout: (_) => doc.save(), name: 'jadwal_kuliah.pdf');
}
