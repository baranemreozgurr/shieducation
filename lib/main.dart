import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'screens/admin_app.dart';
import 'screens/login_screen.dart';
import 'screens/student_app.dart';
import 'screens/teacher_app.dart';
import 'services/db.dart';
import 'services/models.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: AppConfig.supabaseUrl, publishableKey: AppConfig.supabaseAnonKey);
  runApp(const ShieducationApp());
}

class ShieducationApp extends StatefulWidget {
  const ShieducationApp({super.key});

  @override
  State<ShieducationApp> createState() => _ShieducationAppState();
}

class _ShieducationAppState extends State<ShieducationApp> {
  Profile? _profile;
  bool _loading = true;
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    _restore();
    _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.signedOut && mounted && _profile != null) {
        setState(() => _profile = null);
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> _restore() async {
    Profile? p;
    try {
      if (Supabase.instance.client.auth.currentSession != null) {
        p = await Db.currentProfile();
      }
    } catch (_) {
      p = null;
    }
    if (!mounted) return;
    setState(() {
      _profile = p;
      _loading = false;
    });
  }

  Future<void> _logout() async {
    try {
      await Db.signOut();
    } catch (_) {
      // Yerel oturum yine de kapatılır.
    }
    if (mounted) setState(() => _profile = null);
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    final Widget home;
    if (_loading) {
      home = const Scaffold(
        backgroundColor: C.bg,
        body: Center(child: CircularProgressIndicator(color: C.green)),
      );
    } else if (p == null) {
      home = LoginScreen(onLoggedIn: (profile) => setState(() => _profile = profile));
    } else if (p.role == 'student') {
      home = StudentApp(key: ValueKey('student-${p.id}'), profile: p, onLogout: _logout);
    } else if (p.role == 'teacher') {
      home = TeacherApp(key: ValueKey('teacher-${p.id}'), profile: p, onLogout: _logout);
    } else if (p.role == 'admin') {
      home = AdminApp(key: ValueKey('admin-${p.id}'), profile: p, onLogout: _logout);
    } else {
      home = Scaffold(
        backgroundColor: C.bg,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const LogoMark(size: 56),
                const SizedBox(height: 14),
                Text('Bu hesap için tanımlı bir rol yok.', style: tx(15, w: FontWeight.w600)),
                const SizedBox(height: 14),
                PrimaryButton(label: 'Çıkış Yap', onTap: _logout),
              ],
            ),
          ),
        ),
      );
    }
    return MaterialApp(
      title: 'Hedef Akademi',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      home: home,
    );
  }
}
