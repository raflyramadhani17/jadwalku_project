import 'package:flutter/material.dart';
import '../database.dart';
import '../features.dart';
import '../main.dart';
import '../ui.dart';
import 'auth.dart';
import 'calendar.dart';
import 'dashboard.dart';
import 'manage.dart';
import 'schedule.dart';

/// Sidebar di layar lebar, navigasi bawah di HP. Menu Kelola hanya untuk admin.
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _i = 0;

  void _go(int i) => setState(() => _i = i);

  @override
  Widget build(BuildContext context) {
    final admin = Session.isAdmin;
    final pages = <Widget>[
      Dashboard(admin: admin, onGo: _go, active: _i == 0),
      ScheduleView(admin: admin, active: _i == 1),
      CalendarPage(active: _i == 2),
      if (admin) const ManagePage(),
      const ProfilePage(),
    ];
    final menu = <MapEntry<String, IconData>>[
      MapEntry(admin ? 'Dashboard' : 'Beranda', Icons.space_dashboard_rounded),
      const MapEntry('Jadwal', Icons.view_timeline_rounded),
      const MapEntry('Kalender', Icons.calendar_month_rounded),
      if (admin) const MapEntry('Kelola', Icons.storage_rounded),
      const MapEntry('Profil', Icons.person_rounded),
    ];
    final wide = MediaQuery.of(context).size.width >= 900;
    final body = IndexedStack(index: _i, children: [
      for (var k = 0; k < pages.length; k++)
        AnimatedOpacity(opacity: k == _i ? 1 : 0, duration: motion(context, 280), child: pages[k]),
    ]);
    return Scaffold(
      body: wide
          ? Row(children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: SizedBox(
                  width: 228,
                  child: Glass(
                    blur: true,
                    padding: const EdgeInsets.all(14),
                    child: SizedBox(
                      height: double.infinity,
                      child: ListView(children: [
                        Row(children: [
                          Image.asset('assets/images/logo.png', width: 46, height: 46),
                          const SizedBox(width: 8),
                          Text('JadwalKu', style: heading(20)),
                        ]),
                        const SizedBox(height: 26),
                        for (var k = 0; k < menu.length; k++) _NavItem(menu[k], k == _i, () => _go(k)),
                      ]),
                    ),
                  ),
                ),
              ),
              Expanded(child: body),
            ])
          : body,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _i,
              onDestinationSelected: _go,
              destinations: [
                for (final m in menu)
                  NavigationDestination(
                      icon: Icon(m.value), selectedIcon: Icon(m.value, color: Colors.white), label: m.key),
              ],
            ),
    );
  }
}

class _NavItem extends StatefulWidget {
  final MapEntry<String, IconData> item;
  final bool on;
  final VoidCallback tap;
  const _NavItem(this.item, this.on, this.tap);
  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool hover = false;
  @override
  Widget build(BuildContext context) {
    final c = widget.on ? Colors.white : ink;
    return AnimatedContainer(
      duration: motion(context, 200),
      margin: const EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.only(left: hover ? 8 : 0),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: widget.on ? grad : null,
          color: widget.on ? null : (hover ? lavender.withOpacity(.35) : Colors.transparent)),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          leading: Icon(widget.item.value, color: c),
          title: Text(widget.item.key, style: TextStyle(color: c, fontWeight: FontWeight.w700)),
          onTap: widget.tap,
          onFocusChange: (v) => setState(() => hover = v),
          mouseCursor: SystemMouseCursors.click,
        ),
      ),
    ).withHover((v) => setState(() => hover = v));
  }
}

extension on Widget {
  Widget withHover(ValueChanged<bool> f) =>
      MouseRegion(onEnter: (_) => f(true), onExit: (_) => f(false), child: this);
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final u = Session.user!;
    final admin = Session.isAdmin;
    return SafeArea(
      child: ListView(padding: EdgeInsets.symmetric(horizontal: MediaQuery.of(context).size.width >= 900 ? 160 : 24, vertical: 24), children: [
        const SizedBox(height: 20),
        Center(
          child: CircleAvatar(
            radius: 46,
            backgroundColor: purpleSoft,
            child: Icon(admin ? Icons.admin_panel_settings : Icons.school, size: 46, color: purple),
          ),
        ),
        const SizedBox(height: 16),
        Center(child: Text('${u['nama']}', style: heading(22))),
        Center(child: Text('${u['email']}', style: const TextStyle(color: muted))),
        const SizedBox(height: 8),
        Center(
          child: Chip(
            label: Text(admin ? 'Admin' : 'Mahasiswa'),
            backgroundColor: purpleSoft,
            side: BorderSide.none,
          ),
        ),
        const SizedBox(height: 20),
        const ProfileMenu(),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              foregroundColor: violet,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          icon: const Icon(Icons.logout),
          label: const Text('Keluar'),
          onPressed: () async {
            await Session.clear();
            if (!context.mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
          },
        ),
      ]),
    );
  }
}
