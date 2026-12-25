import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../config/validators.dart' as check;
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../society/register_society_screen.dart';
import 'forgot_password_screen.dart';
import 'not_registered_screen.dart';
import 'set_password_screen.dart';

/// Phone or email first. The backend then says: create a password, or enter it.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _askPassword = false;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final identifier = _identifier.text.trim();
    try {
      if (_askPassword) return await auth.login(identifier, _password.text);
      final result = await auth.check(identifier);
      if (!mounted) return;
      if (result.mustCreatePassword) {
        await sendCodeAndOpen(context, identifier, firstTime: true);
      } else {
        setState(() => _askPassword = true);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.status == 404) {
        await openPage(context, const NotRegisteredScreen());
      } else {
        showMessage(context, e.message, error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.page),
              child: Form(
                key: _form,
                child: Column(children: [
                  const AppLogo(),
                  const SizedBox(height: 16),
                  const Text('Hamro Society', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  const Text(
                    'Simple community management for residential societies and Tol Development Organizations in Nepal.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSoft, height: 1.4),
                  ),
                  const SizedBox(height: 28),
                  AppCard(
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      alignment: Alignment.topCenter,
                      child: Column(children: [
                        AppField(
                          label: 'Phone number or email',
                          hint: '9841234567 or name@gmail.com',
                          icon: Icons.person_outline,
                          controller: _identifier,
                          validator: check.phoneOrEmail,
                          keyboard: TextInputType.emailAddress,
                          onChanged: (_) {
                            if (_askPassword) setState(() => _askPassword = false);
                          },
                          onSubmitted: _askPassword ? null : _continue,
                        ),
                        if (_askPassword) ...[
                          AppField(
                            label: 'Password',
                            hint: 'Enter your password',
                            icon: Icons.lock_outline,
                            controller: _password,
                            password: true,
                            validator: check.required,
                            onSubmitted: _continue,
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () =>
                                  openPage(context, ForgotPasswordScreen(identifier: _identifier.text.trim())),
                              child: const Text('Forgot password?'),
                            ),
                          ),
                        ],
                        AppButton(_askPassword ? 'Log in' : 'Continue', onPressed: _continue),
                      ]),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => openPage(context, const RegisterSocietyScreen()),
                    icon: const Icon(Icons.add_home_outlined),
                    label: const Text('Register a new society'),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

class AppLogo extends StatelessWidget {
  const AppLogo({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: 84,
        height: 84,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: const Icon(Icons.home_outlined, size: 56, color: AppColors.primary),
      );
}
