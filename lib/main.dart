import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'database.dart';
import 'pages/auth.dart';
import 'pages/shell.dart';
import 'ui.dart';

// Palet: ungu royal + putih, aksen emas (senada dengan kuncir toga di logo)
const purple = Color(0xFF5B21B6);
const purpleDark = Color(0xFF2A1266);
final theme = ValueNotifier(ThemeMode.light);
bool get isDark => theme.value == ThemeMode.dark;
Future<void> setDark(bool v) async {
  theme.value = v ? ThemeMode.dark : ThemeMode.light;
  await (await SharedPreferences.getInstance()).setBool('dark', v);
}

Color get purpleSoft => isDark ? const Color(0xFF2B2147) : const Color(0xFFF1ECFF);
const muted = Color(0xFF8A84A3);
const gold = Color(0xFFF2B84B);
Color get ink => isDark ? const Color(0xFFEFEAFF) : const Color(0xFF1D1540);

/// Gaya judul (Poppins) untuk heading yang menarik perhatian.
TextStyle heading(double size, {Color? color, FontWeight weight = FontWeight.w700}) =>
    GoogleFonts.poppins(fontSize: size, fontWeight: weight, color: color ?? ink, height: 1.2);

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
        seedColor: purple,
        brightness: isDark ? Brightness.dark : Brightness.light,
        primary: isDark ? const Color(0xFFA98BFF) : purple,
        secondary: gold),
  );
  final text = GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
      .apply(bodyColor: ink, displayColor: ink);
  return base.copyWith(
    textTheme: text,
    scaffoldBackgroundColor: Colors.transparent,
    pageTransitionsTheme: PageTransitionsTheme(
        builders: {for (final p in TargetPlatform.values) p: const _SoftTransition()}),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: heading(21),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? const Color(0xFF261D40) : Colors.white.withOpacity(.85),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: purpleSoft)),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: purple, width: 1.5)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: purple,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: isDark ? const Color(0xFF1A1330) : Colors.white,
      indicatorColor: purple,
      elevation: 10,
      shadowColor: purple,
      labelTextStyle: WidgetStatePropertyAll(
          GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600)),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide(color: purpleSoft),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: purpleDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

class _SoftTransition extends PageTransitionsBuilder {
  const _SoftTransition();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context,
      Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    final a = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
          position: Tween(begin: const Offset(0, .04), end: Offset.zero).animate(a),
          child: Aurora(child: child)),
    );
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final sp = await SharedPreferences.getInstance();
  theme.value = (sp.getBool('dark') ?? false) ? ThemeMode.dark : ThemeMode.light;
  runApp(const JadwalKuApp());
}

class JadwalKuApp extends StatefulWidget {
  const JadwalKuApp({super.key});
  @override
  State<JadwalKuApp> createState() => _JadwalKuAppState();
}

class _JadwalKuAppState extends State<JadwalKuApp> {
  @override
  void initState() {
    super.initState();
    theme.addListener(_repaint);
  }

  @override
  void dispose() {
    theme.removeListener(_repaint);
    super.dispose();
  }

  // Bangun ulang semua elemen (tanpa menghapus state) agar warna ikut berganti.
  void _repaint() {
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    setState(() {});
    (context as Element).visitChildren(visit);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'JadwalKu',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const SplashPage(),
    );
  }
}

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    await Future.wait([Session.restore(), Future.delayed(const Duration(seconds: 2))]);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => Session.user == null ? const LoginPage() : const Shell()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [purple, purpleDark]),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/images/logo.png', width: 240, height: 240),
            const SizedBox(height: 36),
            const CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }
}
