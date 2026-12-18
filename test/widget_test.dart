import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shieducation/format.dart';
import 'package:shieducation/screens/login_screen.dart';
import 'package:shieducation/theme.dart';
import 'package:shieducation/widgets.dart';

Future<void> _phone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(393 * 3, 852 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _loginApp() => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      home: LoginScreen(onLoggedIn: (_) {}),
    );

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final loader = FontLoader('Inter')..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
    await loader.load();
  });

  testWidgets('Giriş ekranı alanları ve demo hesapları gösterir', (tester) async {
    await _phone(tester);
    await tester.pumpWidget(_loginApp());
    expect(find.text('Hedef Akademi'), findsOneWidget);
    expect(find.text('Giriş Yap'), findsNWidgets(2));
    expect(find.widgetWithText(PrimaryButton, 'Giriş Yap'), findsOneWidget);
    expect(find.textContaining('E-posta', findRichText: true), findsWidgets);
    expect(find.textContaining('Şifre', findRichText: true), findsWidgets);
    expect(find.text('Yönetici'), findsOneWidget);
    expect(find.text('Öğretmen'), findsOneWidget);
    expect(find.text('Öğrenci'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Boş girişte doğrulama hatası verir', (tester) async {
    await _phone(tester);
    await tester.pumpWidget(_loginApp());
    await tester.tap(find.widgetWithText(PrimaryButton, 'Giriş Yap'));
    await tester.pumpAndSettle();
    expect(find.text('E-posta ve şifre zorunlu.'), findsOneWidget);
  });

  testWidgets('Demo hesap seçimi e-posta ve şifreyi doldurur', (tester) async {
    await _phone(tester);
    await tester.pumpWidget(_loginApp());
    await tester.ensureVisible(find.text('Öğrenci'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Öğrenci'));
    await tester.pumpAndSettle();
    expect(find.text('ogrenci@hedefakademi.com'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Tarih ve saat yardımcıları', () {
    expect(slotRange(0), '09:00 – 09:45');
    expect(slotRange(5), '15:00 – 15:45');
    expect(isoDate(DateTime(2026, 3, 5)), '2026-03-05');
    expect(trDateLong(DateTime(2026, 12, 17)), '17 Aralık Perşembe');
    expect(dayIndex(DateTime(2026, 12, 14)), 0); // Pazartesi
    expect(initialsOf('Ahmet Yılmaz'), 'AY');
    expect(kTimeOptions.first, '08:00');
    expect(kTimeOptions.contains('15:30'), isTrue);
  });
}
