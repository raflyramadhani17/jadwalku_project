import 'package:flutter/material.dart';
import '../database.dart';
import '../main.dart';
import '../ui.dart';
import 'shell.dart';

String dbError(Object e) => 'Database error: $e';

void snack(BuildContext c, String msg) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(msg)));

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _k = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pw = TextEditingController();
  String _role = 'mahasiswa';
  bool _hide = true, _busy = false;

  Future<void> _login() async {
    if (!_k.currentState!.validate()) return;
    setState(() => _busy = true);
    Map<String, Object?>? u;
    try {
      u = await DB.login(_email.text, _pw.text);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      return snack(context, dbError(e));
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (u == null) return snack(context, 'Email atau password salah');
    if (u['role'] != _role) {
      return snack(context,
          _role == 'admin' ? 'Akun ini bukan akun admin' : 'Gunakan login Admin untuk akun ini');
    }
    await Session.start(u);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const Shell()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Glass(
          blur: true,
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _k,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Image.asset('assets/images/logo.png', width: 84, height: 84),
                const Calendar3D(size: 96),
              ]),
              const SizedBox(height: 22),
              Text('Selamat Datang', style: heading(30)),
              const Text('Masuk untuk melihat jadwal kuliah',
                  style: TextStyle(color: muted)),
              const SizedBox(height: 26),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'mahasiswa', label: Text('Mahasiswa'), icon: Icon(Icons.school)),
                    ButtonSegment(value: 'admin', label: Text('Admin'), icon: Icon(Icons.admin_panel_settings)),
                  ],
                  selected: {_role},
                  onSelectionChanged: (s) => setState(() => _role = s.first),
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                    labelText: 'Email', prefixIcon: Icon(Icons.email_outlined)),
                validator: (v) => (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _pw,
                obscureText: _hide,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_hide ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
                validator: (v) => (v == null || v.isEmpty) ? 'Password wajib diisi' : null,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _login,
                child: _busy
                    ? const SizedBox(height: 22, width: 22,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Masuk'),
              ),
              if (_role == 'mahasiswa')
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const RegisterPage())),
                    child: const Text('Belum punya akun? Daftar'),
                  ),
                ),
            ]),
          ),
          ),
          ),
          ),
        ),
      ),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _k = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();

  Future<void> _reg() async {
    if (!_k.currentState!.validate()) return;
    bool ok;
    try {
      ok = await DB.register(_nama.text, _email.text, _pw.text);
    } catch (e) {
      if (mounted) snack(context, dbError(e));
      return;
    }
    if (!mounted) return;
    if (!ok) return snack(context, 'Email sudah terdaftar');
    snack(context, 'Registrasi berhasil, silakan login');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registrasi Mahasiswa')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _k,
          child: Column(children: [
            TextFormField(
              controller: _nama,
              decoration: const InputDecoration(
                  labelText: 'Nama Lengkap', prefixIcon: Icon(Icons.person_outline)),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                  labelText: 'Email', prefixIcon: Icon(Icons.email_outlined)),
              validator: (v) => (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _pw,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: 'Password', prefixIcon: Icon(Icons.lock_outline)),
              validator: (v) => (v == null || v.length < 6) ? 'Minimal 6 karakter' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _pw2,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: 'Ulangi Password', prefixIcon: Icon(Icons.lock_outline)),
              validator: (v) => v != _pw.text ? 'Password tidak sama' : null,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _reg, child: const Text('Daftar')),
          ]),
        ),
      ),
    );
  }
}
