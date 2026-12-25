import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamro_society_app/config/routes.dart';
import 'package:hamro_society_app/main.dart';
import 'package:hamro_society_app/models/community.dart';
import 'package:hamro_society_app/screens/auth/forgot_password_screen.dart';
import 'package:hamro_society_app/screens/auth/not_registered_screen.dart';
import 'package:hamro_society_app/screens/auth/select_society_screen.dart';
import 'package:hamro_society_app/screens/auth/set_password_screen.dart';
import 'package:hamro_society_app/screens/complaints/complaint_screen.dart';
import 'package:hamro_society_app/screens/complaints/complaints_screen.dart';
import 'package:hamro_society_app/screens/developer/society_review_screen.dart';
import 'package:hamro_society_app/screens/emergency/emergency_screen.dart';
import 'package:hamro_society_app/screens/members/households_screen.dart';
import 'package:hamro_society_app/screens/members/member_form_screen.dart';
import 'package:hamro_society_app/screens/members/member_screen.dart';
import 'package:hamro_society_app/screens/members/members_screen.dart';
import 'package:hamro_society_app/screens/money/create_invoices_screen.dart';
import 'package:hamro_society_app/screens/money/fee_types_screen.dart';
import 'package:hamro_society_app/screens/money/funds_screen.dart';
import 'package:hamro_society_app/screens/money/invoice_screen.dart';
import 'package:hamro_society_app/screens/money/invoices_screen.dart';
import 'package:hamro_society_app/screens/money/my_payments_screen.dart';
import 'package:hamro_society_app/screens/money/record_payment_screen.dart';
import 'package:hamro_society_app/screens/money/transactions_screen.dart';
import 'package:hamro_society_app/screens/notices/manage_notices_screen.dart';
import 'package:hamro_society_app/screens/notices/notices_screen.dart';
import 'package:hamro_society_app/screens/notices/notifications_screen.dart';
import 'package:hamro_society_app/screens/profile/profile_screen.dart';
import 'package:hamro_society_app/screens/society/my_requests_screen.dart';
import 'package:hamro_society_app/screens/society/register_society_screen.dart';
import 'package:hamro_society_app/screens/voting/proposal_screen.dart';
import 'package:hamro_society_app/screens/voting/proposals_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_api.dart';

final _alert = EmergencyAlert.fromJson({
  'id': 'e1', 'alertType': 'FIRE', 'severity': 'CRITICAL', 'title': 'Fire emergency near the main gate', //
  'message': 'Help', 'status': 'ACTIVE', 'sentBy': 'Sita', 'sentAt': '2026-12-20T10:00:00',
});

final _screens = <String, Widget Function()>{
  'forgot password': () => const ForgotPasswordScreen(identifier: '9841234567'),
  'set password': () => const SetPasswordScreen(identifier: '9841234567', firstTime: true),
  'not registered': () => const NotRegisteredScreen(),
  'select society': () => const SelectSocietyScreen(),
  'register society': () => const RegisterSocietyScreen(),
  'my requests': () => const MyRequestsScreen(),
  'society review': () => const SocietyReviewScreen(id: 's1'),
  'members': () => const MembersScreen(),
  'directory': () => const DirectoryScreen(),
  'member': () => const MemberScreen(id: 'm1'),
  'member form': () => const MemberFormScreen(),
  'households': () => const HouseholdsScreen(),
  'household': () => const HouseholdScreen(id: 'h1'),
  'household form': () => const HouseholdFormScreen(),
  'my payments': () => const MyPaymentsScreen(),
  'invoices': () => const InvoicesScreen(),
  'invoice': () => const InvoiceScreen(id: 'i1'),
  'create invoices': () => const CreateInvoicesScreen(),
  'fee types': () => const FeeTypesScreen(),
  'fee type form': () => const FeeTypeFormScreen(),
  'record payment': () => const RecordPaymentScreen(),
  'funds': () => const FundsScreen(),
  'fund form': () => const FundFormScreen(),
  'transactions': () => const TransactionsScreen(),
  'expense form': () => const ExpenseFormScreen(funds: []),
  'notices': () => const NoticesScreen(),
  'notice': () => const NoticeScreen(id: 'n1'),
  'manage notices': () => const ManageNoticesScreen(),
  'notice form': () => const NoticeFormScreen(),
  'notifications': () => const NotificationsScreen(),
  'proposals': () => const ProposalsScreen(),
  'proposal voting': () => const ProposalScreen(id: 'v1'),
  'proposal result': () => const ProposalScreen(id: 'v2'),
  'proposal form': () => const ProposalFormScreen(),
  'complaints': () => const ComplaintsScreen(manage: true),
  'complaint': () => const ComplaintScreen(id: 'c1'),
  'complaint form': () => const ComplaintFormScreen(),
  'emergency': () => const EmergencyScreen(),
  'send alert': () => const SendAlertScreen(),
  'alert': () => AlertScreen(alert: _alert),
  'profile': () => const ProfileScreen(),
};

/// Not pumpAndSettle: a loading spinner never settles.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Scrolls through the page, so parts below the screen are built and checked too.
Future<void> scrollThrough(WidgetTester tester) async {
  final lists = find.byWidgetPredicate((w) => w is ListView && w.scrollDirection == Axis.vertical);
  for (var i = 0; i < 8 && lists.evaluate().isNotEmpty; i++) {
    await tester.drag(lists.last, const Offset(0, -400), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void smallPhone(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 568);
  tester.platformDispatcher.textScaleFactorTestValue = 1.2;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Opens every screen in one [mode] and checks that nothing overflows or crashes.
void testAllScreens(Mode mode) {
  setUpAll(loadFonts);
  for (final MapEntry(key: name, value: build) in _screens.entries) {
    testWidgets('$name fits a small phone (${mode.name})', (tester) async {
      smallPhone(tester);
      final unknown = <String>[];
      await tester.pumpWidget(HamroSocietyApp(api: fakeApi(role: 'ADMIN', mode: mode, onUnknown: unknown.add)));
      await settle(tester);
      navigatorKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => build()));
      await settle(tester);
      await scrollThrough(tester);
      // The keyboard covers about half of the screen
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(unknown, isEmpty);
    });
  }
}

/// The default test font draws every letter as a wide square. This uses the real one.
Future<void> loadFonts() async {
  final folder = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  for (final (family, files) in [
    ('Roboto', ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf']),
    ('MaterialIcons', ['materialicons-regular.otf']),
  ]) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(File('$folder/$file').readAsBytes().then((b) => ByteData.sublistView(b)));
    }
    await loader.load();
  }
}
