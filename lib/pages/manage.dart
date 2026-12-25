import 'package:flutter/material.dart';
import '../database.dart';
import '../main.dart';
import '../ui.dart';
import 'auth.dart';

/// Kelola Data (khusus admin): mata kuliah, dosen pengampu, semester & tahun akademik.
/// Kelas, SKS, ruang, dan jumlah peserta diatur di Form Tambah/Edit Jadwal.
class ManagePage extends StatelessWidget {
  const ManagePage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kelola Data'),
          bottom: const TabBar(
            labelColor: violet,
            indicatorColor: purple,
            tabs: [Tab(text: 'Mata Kuliah'), Tab(text: 'Dosen'), Tab(text: 'Semester')],
          ),
        ),
        body: const TabBarView(children: [
          ManageList(table: 'matkul', fields: [['nama', 'Nama Mata Kuliah']]),
          ManageList(table: 'dosen', fields: [['nama', 'Nama Dosen'], ['nip', 'NIP']]),
          ManageList(table: 'periode', fields: [['semester', 'Semester (Ganjil/Genap)'], ['tahun', 'Tahun Akademik (2026/2027)']]),
        ]),
      ),
    );
  }
}

class ManageList extends StatefulWidget {
  final String table;
  final List<List<String>> fields; // [kolom, label]
  const ManageList({super.key, required this.table, required this.fields});
  @override
  State<ManageList> createState() => _ManageListState();
}

class _ManageListState extends State<ManageList> {
  List<Map<String, Object?>> rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    rows = await DB.all(widget.table);
    if (mounted) setState(() {});
  }

  String _title(Map<String, Object?> r) => widget.table == 'periode'
      ? 'Semester ${r['semester']} ${r['tahun']}'
      : '${r['nama']}';

  String _sub(Map<String, Object?> r) {
    if (widget.table == 'dosen') return '${r['nip'] ?? ''}';
    if (widget.table == 'periode') return r['aktif'] == 1 ? 'Periode aktif' : '';
    return '';
  }

  Future<void> _edit([Map<String, Object?>? r]) async {
    final ctrls = {
      for (final f in widget.fields) f[0]: TextEditingController(text: '${r?[f[0]] ?? ''}')
    };
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(r == null ? 'Tambah' : 'Edit'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final f in widget.fields)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: TextField(
                    controller: ctrls[f[0]], decoration: InputDecoration(labelText: f[1])),
              ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    final vals = {for (final e in ctrls.entries) e.key: e.value.text.trim()};
    final required = widget.table == 'dosen' ? ['nama'] : widget.fields.map((f) => f[0]).toList();
    if (required.any((k) => vals[k]!.isEmpty)) {
      if (mounted) snack(context, 'Data belum lengkap');
      return;
    }
    try {
      final id = r?['id'] as int?;
      final newId = await DB.save(widget.table, vals, id);
      if (widget.table == 'periode' && id == null && rows.isEmpty) await DB.setAktif(newId);
    } catch (_) {
      if (mounted) snack(context, 'Gagal menyimpan (nama mungkin sudah ada)');
    }
    _load();
  }

  Future<void> _delete(Map<String, Object?> r) async {
    final ok = await DB.remove(widget.table, r['id'] as int);
    if (!ok && mounted) snack(context, 'Tidak bisa dihapus, masih dipakai di jadwal');
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: gold,
        foregroundColor: purpleDark,
        onPressed: () => _edit(),
        child: const Icon(Icons.add),
      ),
      body: rows.isEmpty
          ? const Center(child: Text('Belum ada data', style: TextStyle(color: muted)))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              itemCount: rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (c, i) {
                final r = rows[i];
                final sub = _sub(r);
                return Container(
                  decoration: BoxDecoration(
                      color: purpleSoft, borderRadius: BorderRadius.circular(14)),
                  child: ListTile(
                    title: Text(_title(r), style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: sub.isEmpty ? null : Text(sub),
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) async {
                        if (v == 'edit') _edit(r);
                        if (v == 'del') _delete(r);
                        if (v == 'aktif') {
                          await DB.setAktif(r['id'] as int);
                          _load();
                        }
                      },
                      itemBuilder: (_) => [
                        if (widget.table == 'periode' && r['aktif'] != 1)
                          const PopupMenuItem(value: 'aktif', child: Text('Jadikan aktif')),
                        const PopupMenuItem(value: 'edit', child: Text('Edit')),
                        const PopupMenuItem(value: 'del', child: Text('Hapus')),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
