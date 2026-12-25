import 'package:flutter/material.dart';
import '../database.dart';
import '../features.dart';
import '../main.dart';
import '../models.dart';
import '../ui.dart';
import 'schedule.dart';

/// Dashboard Mahasiswa dan Dashboard Admin.
class Dashboard extends StatefulWidget {
  final bool admin, active;
  final void Function(int) onGo;
  const Dashboard({super.key, required this.admin, required this.onGo, this.active = true});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  List<Jadwal> today = [], all = [];
  Map<String, int> stat = {};
  String periode = '-';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(Dashboard old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) load();
  }

  Future<void> load() async {
    final per = (await DB.all('periode')).where((e) => e['aktif'] == 1).toList();
    int? pid;
    periode = '-';
    if (per.isNotEmpty) {
      pid = per.first['id'] as int;
      periode = 'Semester ${per.first['semester']} ${per.first['tahun']}';
    }
    final list = await DB.jadwalList(periodeId: pid ?? -1);
    final wd = DateTime.now().weekday; // 1=Senin
    final h = wd <= 6 ? hariList[wd - 1] : null;
    stat = {
      'Mata Kuliah': list.length,
      'Total SKS': list.fold<int>(0, (a, b) => a + b.sks),
      if (widget.admin) 'Dosen': await DB.count('dosen'),
      if (widget.admin) 'Semester': await DB.count('periode'),
    };
    all = list;
    today = list.where((e) => e.hari == h).toList();
    loading = false;
    if (mounted) setState(() {});
  }

  void _open(Jadwal j) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => JadwalDetail(j: j)));

  Widget _hero(bool wide) {
    final h = DateTime.now().hour;
    final salam = h < 11 ? 'Selamat pagi' : h < 15 ? 'Selamat siang' : h < 18 ? 'Selamat sore' : 'Selamat malam';
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: grad,
          boxShadow: [BoxShadow(color: purple.withOpacity(.35), blurRadius: 30, offset: const Offset(0, 14))]),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$salam, ${Session.user?['nama'] ?? ''}', style: heading(wide ? 30 : 21, color: Colors.white)),
            const SizedBox(height: 10),
            Text(today.isEmpty ? 'Tidak ada kuliah hari ini.' : 'Ada ${today.length} kuliah hari ini.',
                style: const TextStyle(color: Colors.white)),
            Text(widget.admin ? 'Admin, $periode' : periode, style: const TextStyle(color: lavender)),
            const SizedBox(height: 16),
            Wrap(spacing: 10, runSpacing: 8, children: [
              _cta('Lihat jadwal', Icons.view_timeline_rounded, () => widget.onGo(1)),
              if (widget.admin) _cta('Kelola data', Icons.storage_rounded, () => widget.onGo(3)),
            ]),
          ]),
        ),
        Calendar3D(size: wide ? 180 : 92),
      ]),
    );
  }

  Widget _cta(String t, IconData i, VoidCallback f) => TextButton.icon(
      style: TextButton.styleFrom(backgroundColor: Colors.white, foregroundColor: purpleDark),
      onPressed: f,
      icon: Icon(i, size: 18),
      label: Text(t));

  Widget _panel(String title, List<Widget> children) => Glass(
        blur: true,
        child: SizedBox(
          width: double.infinity,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: heading(17)),
            const SizedBox(height: 8),
            ...children,
          ]),
        ),
      );

  Widget _line(IconData i, String t, String s, {VoidCallback? onTap}) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(i, color: violet),
      title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(s),
      onTap: onTap);

  @override
  Widget build(BuildContext context) {
    if (loading) return const SafeArea(child: Skeleton());
    const icons = [Icons.menu_book_rounded, Icons.auto_graph_rounded, Icons.person_rounded, Icons.school_rounded];
    const colors = [violet, Color(0xFFE0568B), Color(0xFF0E9F9A), Color(0xFFD98A1F)];
    // Diturunkan dari data yang sudah ada (id terbesar = paling baru ditambahkan).
    final recent = [...all]..sort((a, b) => b.id.compareTo(a.id));
    return SafeArea(
      child: LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 820;
        final cols = wide ? stat.length : 2;
        final cardW = (box.maxWidth.clamp(0, 1180) - 40 - (cols - 1) * 14) / cols;
        final timeline = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Jadwal hari ini', style: heading(19)),
          const SizedBox(height: 12),
          if (today.isEmpty)
            const Glass(child: Row(children: [Calendar3D(size: 70), SizedBox(width: 14), Expanded(child: Text('Hari ini kosong. Cek kalender untuk jadwal berikutnya.'))])),
          for (final j in today) TimelineItem(j: j, onTap: () => _open(j)),
        ]);
        final side = Column(children: [
          _panel('Pengumuman akademik', [
            _line(Icons.campaign_rounded, 'Periode aktif', periode),
            _line(Icons.event_available_rounded, 'Kalender kuliah', 'Lihat jadwal mingguan dan bulanan', onTap: () => widget.onGo(2)),
          ]),
          const SizedBox(height: 14),
          _panel('Jadwal terbaru ditambahkan', [
            if (recent.isEmpty) const Text('Belum ada jadwal.'),
            for (final j in recent.take(3))
              _line(Icons.add_circle_rounded, j.matkul, '${j.hari}, ${j.jam}', onTap: () => _open(j)),
          ]),
        ]);
        return RefreshIndicator(
          onRefresh: load,
          child: ListView(padding: const EdgeInsets.all(20), children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1140),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _hero(wide),
                  const SizedBox(height: 16),
                  NextClass(list: all),
                  const SizedBox(height: 22),
                  Wrap(spacing: 14, runSpacing: 14, children: [
                    for (var i = 0; i < stat.length; i++)
                      SizedBox(
                        width: cardW.toDouble(),
                        child: Glass(
                          onTap: () {},
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Icon3D(icons[i], color: colors[i]),
                            const SizedBox(height: 14),
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: stat.values.elementAt(i).toDouble()),
                              duration: motion(context, 900),
                              curve: Curves.easeOutCubic,
                              builder: (_, v, __) => Text('${v.round()}', style: heading(34)),
                            ),
                            Text(stat.keys.elementAt(i)),
                          ]),
                        ),
                      ),
                  ]),
                  const SizedBox(height: 24),
                  if (wide)
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(flex: 3, child: timeline),
                      const SizedBox(width: 20),
                      Expanded(flex: 2, child: side),
                    ])
                  else ...[timeline, const SizedBox(height: 10), side],
                ]),
              ),
            ),
          ]),
        );
      }),
    );
  }
}
