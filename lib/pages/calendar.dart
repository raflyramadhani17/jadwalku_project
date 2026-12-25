import 'package:flutter/material.dart';
import '../database.dart';
import '../main.dart';
import '../models.dart';
import '../ui.dart';
import 'schedule.dart';

/// Kalender baca-saja: jadwal mingguan periode aktif diulang per hari.
class CalendarPage extends StatefulWidget {
  final bool active;
  const CalendarPage({super.key, required this.active});
  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  List<Jadwal>? data;
  bool monthly = false;
  DateTime sel = DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(CalendarPage old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _load();
  }

  Future<void> _load() async {
    data = await DB.aktifList();
    if (mounted) setState(() {});
  }

  List<Jadwal> _on(DateTime d) =>
      d.weekday > 6 ? [] : data!.where((j) => j.hari == hariList[d.weekday - 1]).toList();

  void _shift(int n) => setState(() => sel = monthly
      ? DateTime(sel.year, sel.month + n, 1)
      : DateTime(sel.year, sel.month, sel.day + 7 * n));

  Widget _day(DateTime d) {
    final on = DateUtils.isSameDay(d, sel);
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: on ? purple : purpleSoft,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => sel = d),
          child: SizedBox(
            height: 54,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('${d.day}', style: heading(14, color: on ? Colors.white : ink)),
              const SizedBox(height: 4),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (final j in _on(d).take(3))
                  Container(width: 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(color: on ? Colors.white : subjectColor(j), shape: BoxShape.circle)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (data == null) return const SafeArea(child: Skeleton());
    const bulan = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
    final first = monthly ? DateTime(sel.year, sel.month, 1) : DateTime(sel.year, sel.month, sel.day - sel.weekday + 1);
    final lead = monthly ? first.weekday - 1 : 0;
    final count = monthly ? DateUtils.getDaysInMonth(sel.year, sel.month) : 7;
    final cells = <Widget>[
      for (var i = 0; i < lead; i++) const SizedBox(),
      for (var i = 0; i < count; i++) _day(DateTime(first.year, first.month, first.day + i)),
    ];
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox());
    }
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Text('Kalender akademik', style: heading(24)),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: const [ButtonSegment(value: false, label: Text('Mingguan')), ButtonSegment(value: true, label: Text('Bulanan'))],
              selected: {monthly},
              onSelectionChanged: (s) => setState(() => monthly = s.first),
            ),
            const SizedBox(height: 12),
            Glass(
              padding: const EdgeInsets.all(10),
              child: Column(children: [
                Row(children: [
                  IconButton(tooltip: 'Sebelumnya', onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left)),
                  Expanded(child: Text('${bulan[sel.month - 1]} ${sel.year}', textAlign: TextAlign.center, style: heading(16))),
                  IconButton(tooltip: 'Berikutnya', onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right)),
                ]),
                Row(children: [
                  for (final h in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'])
                    Expanded(child: Text(h, textAlign: TextAlign.center, style: const TextStyle(color: muted))),
                ]),
                for (var r = 0; r < cells.length; r += 7)
                  Row(children: [for (final c in cells.sublist(r, r + 7)) Expanded(child: c)]),
              ]),
            ),
            const SizedBox(height: 18),
            Text('${sel.day} ${bulan[sel.month - 1]} ${sel.year}', style: heading(17)),
            const SizedBox(height: 10),
            if (_on(sel).isEmpty) const Text('Tidak ada kuliah pada tanggal ini.'),
            for (final j in _on(sel))
              TimelineItem(j: j, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => JadwalDetail(j: j)))),
          ]),
        ),
      ),
    );
  }
}
