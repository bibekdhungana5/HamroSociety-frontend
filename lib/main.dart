import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'config/routes.dart';
import 'config/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/notification_provider.dart';
import 'screens/root_screen.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'services/complaint_service.dart';
import 'services/emergency_service.dart';
import 'services/fee_service.dart';
import 'services/fund_service.dart';
import 'services/household_service.dart';
import 'services/member_service.dart';
import 'services/notice_service.dart';
import 'services/notification_service.dart';
import 'services/payment_service.dart';
import 'services/proposal_service.dart';
import 'services/society_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(HamroSocietyApp(api: ApiClient()));
}

class HamroSocietyApp extends StatelessWidget {
  const HamroSocietyApp({super.key, required this.api});

  final ApiClient api;

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          Provider(create: (_) => SocietyService(api)),
          Provider(create: (_) => MemberService(api)),
          Provider(create: (_) => HouseholdService(api)),
          Provider(create: (_) => FeeService(api)),
          Provider(create: (_) => PaymentService(api)),
          Provider(create: (_) => FundService(api)),
          Provider(create: (_) => NoticeService(api)),
          Provider(create: (_) => NotificationService(api)),
          Provider(create: (_) => ProposalService(api)),
          Provider(create: (_) => ComplaintService(api)),
          Provider(create: (_) => EmergencyService(api)),
          ChangeNotifierProvider(create: (_) => AuthProvider(api, AuthService(api))..start()),
          ChangeNotifierProvider(create: (context) => NotificationProvider(context.read<NotificationService>())),
        ],
        child: MaterialApp(
          title: 'Hamro Society',
          debugShowCheckedModeBanner: false,
          navigatorKey: navigatorKey,
          theme: buildTheme(),
          home: const RootScreen(),
        ),
      );
}
