import 'package:flutter/material.dart';

import '../services/db.dart';
import '../services/models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'common.dart';

class LoginScreen extends StatefulWidget {
  final ValueChanged<Profile> onLoggedIn;
  const LoginScreen({super.key, required this.onLoggedIn});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _showPass = false;
  String? _error;

  static const _demoAccounts = [
    ('Yönetici', 'yonetici@hedefakademi.com'),
    ('Öğretmen', 'ogretmen@hedefakademi.com'),
    ('Öğrenci', 'ogrenci@hedefakademi.com'),
  ];
  static const _demoPass = 'Hedef2026!';

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final email = _email.text.trim();
    final pass = _password.text;
    if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'E-posta ve şifre zorunlu.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final profile = await Db.signIn(email, pass);
      if (!mounted) return;
      widget.onLoggedIn(profile);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = errorText(e);
      });
    }
  }

  void _fill(String email) {
    setState(() {
      _email.text = email;
      _password.text = _demoPass;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: PhoneFrame(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 30, 20, 24),
            children: spaced([
              const Center(child: LogoMark(size: 66)),
              const SizedBox(height: 4),
              Center(child: Text('Hedef Akademi', style: tx(24, w: FontWeight.w700))),
              Center(child: Text('Mobil Portal', style: tx(13.5, w: FontWeight.w500, color: C.greenDark))),
              const SizedBox(height: 8),
              CardBox(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Giriş Yap', style: tx(19, w: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text('Okul e-posta adresin ve şifrenle giriş yap.', style: tx(13, color: C.sub, h: 1.4)),
                    const SizedBox(height: 16),
                    const FieldLabel('E-posta', required: true),
                    AppInput(
                      controller: _email,
                      hint: 'ornek@hedefakademi.com',
                      keyboardType: TextInputType.emailAddress,
                      prefix: const Icon(Icons.mail_outline_rounded, size: 18, color: C.greenDark),
                    ),
                    const SizedBox(height: 12),
                    const FieldLabel('Şifre', required: true),
                    Stack(
                      alignment: Alignment.centerRight,
                      children: [
                        AppInput(
                          controller: _password,
                          hint: 'Şifreni gir',
                          obscureText: !_showPass,
                          prefix: const Icon(Icons.lock_outline_rounded, size: 18, color: C.greenDark),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: IconButton(
                            onPressed: () => setState(() => _showPass = !_showPass),
                            icon: Icon(_showPass ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 19, color: C.sub),
                            tooltip: _showPass ? 'Şifreyi gizle' : 'Şifreyi göster',
                          ),
                        ),
                      ],
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(color: C.redSoft, borderRadius: BorderRadius.circular(12)),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.error_outline_rounded, color: C.red, size: 17),
                            const SizedBox(width: 7),
                            Expanded(child: Text(_error!, style: tx(12.5, w: FontWeight.w500, color: C.red, h: 1.35))),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: _busy ? 'Giriş yapılıyor…' : 'Giriş Yap',
                      height: 48,
                      onTap: _busy ? null : _submit,
                    ),
                  ],
                ),
              ),
              CardBox(
                color: C.greenSoft,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.info_outline_rounded, size: 17, color: C.greenDark),
                        const SizedBox(width: 7),
                        Expanded(child: Text('Demo hesapları', style: tx(14, w: FontWeight.w600, color: C.greenDark))),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text('Denemek için bir rol seç; e-posta ve şifre otomatik dolar.', style: tx(12, color: C.sub, h: 1.4)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final a in _demoAccounts)
                          Material(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(99),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(99),
                              onTap: _busy ? null : () => _fill(a.$2),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                child: Text(a.$1, style: tx(12.5, w: FontWeight.w600, color: C.greenDark)),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Text('Ortak demo şifresi: $_demoPass', style: tx(11.5, color: C.sub)),
                  ],
                ),
              ),
              Center(
                child: Text(
                  'Hesabın yok mu? Kayıt için okul yönetimine başvur.',
                  textAlign: TextAlign.center,
                  style: tx(12, color: C.sub),
                ),
              ),
            ], 12),
          ),
        ),
      ),
    );
  }
}
