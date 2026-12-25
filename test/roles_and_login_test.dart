import 'package:flutter_test/flutter_test.dart';
import 'package:hamro_society_app/config/routes.dart';
import 'package:hamro_society_app/main.dart';
import 'package:hamro_society_app/screens/auth/login_screen.dart';
import 'package:hamro_society_app/screens/members/members_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'all_screens.dart';
import 'fake_api.dart';

void main() {
  setUpAll(loadFonts);

  for (final role in ['RESIDENT', 'COMMITTEE', 'ADMIN', 'DEVELOPER']) {
    testWidgets('$role can open every tab', (tester) async {
      smallPhone(tester);
      await tester.pumpWidget(HamroSocietyApp(api: fakeApi(role: role)));
      await settle(tester);
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byType(NavigationDestination).at(i));
        await settle(tester);
        await scrollThrough(tester);
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('only admin and committee get the dashboard', (tester) async {
    await tester.pumpWidget(HamroSocietyApp(api: fakeApi(role: 'RESIDENT')));
    await settle(tester);
    expect(find.text('Dashboard'), findsNothing);
    expect(find.text('Resident view'), findsNothing);
    expect(find.text('Namaste, Hari'), findsOneWidget);
  });

  testWidgets('committee cannot add members, admin can', (tester) async {
    for (final (role, count) in [('COMMITTEE', findsNothing), ('ADMIN', findsOneWidget)]) {
      await tester.pumpWidget(HamroSocietyApp(key: ValueKey(role), api: fakeApi(role: role)));
      await settle(tester);
      navigatorKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => const MembersScreen()));
      await settle(tester);
      expect(find.text('Add'), count);
    }
  });

  testWidgets('login asks for the phone first, then the password', (tester) async {
    smallPhone(tester);
    await tester.pumpWidget(HamroSocietyApp(api: fakeApi()));
    await settle(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Password'), findsNothing);
    await tester.enterText(find.byType(TextFormField), '9841234567');
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
