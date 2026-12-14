import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:diacare_doctor/main.dart';
import 'package:diacare_doctor/providers/doctor_auth_provider.dart';
import 'package:diacare_doctor/providers/theme_provider.dart';

void main() {
  testWidgets('Doctor app renders login screen when unauthenticated', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    final themeProvider = DoctorThemeProvider();
    await themeProvider.init();
    final authProvider = DoctorAuthProvider();
    await authProvider.initSession();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<DoctorThemeProvider>.value(value: themeProvider),
          ChangeNotifierProvider<DoctorAuthProvider>.value(value: authProvider),
        ],
        child: const DiaCareDoctorApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Doctor Sign In / Register'), findsOneWidget);
    expect(find.text('Send OTP'), findsOneWidget);
    expect(find.byType(TextFormField), findsOneWidget);
  });
}
