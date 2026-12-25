import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../config/validators.dart' as check;
import '../../models/auth.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';

/// Sends the email code, then opens the screen to type it.
Future<void> sendCodeAndOpen(BuildContext context, String identifier, {required bool firstTime}) async {
  CodeSent? sent;
  try {
    sent = await context.read<AuthProvider>().sendCode(identifier);
  } on ApiException catch (e) {
    if (!context.mounted) return;
    showMessage(context, e.message, error: true);
    if (e.status != 429) return; // 429: a code was sent a moment ago, and it still works
  }
  if (context.mounted) {
    await openPage(context, SetPasswordScreen(identifier: identifier, firstTime: firstTime, sent: sent));
  }
}

/// Used for the first login and for a forgotten password.
class SetPasswordScreen extends StatefulWidget {
  const SetPasswordScreen({super.key, required this.identifier, required this.firstTime, this.sent});

  final String identifier;
  final bool firstTime;
  final CodeSent? sent;

  @override
  State<SetPasswordScreen> createState() => _SetPasswordScreenState();
}

class _SetPasswordScreenState extends State<SetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _again = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await runAction(context, () => auth.setPassword(widget.identifier, _code.text, _password.text),
        done: 'Password saved');
    if (ok) backToFirstPage();
  }

  @override
  Widget build(BuildContext context) {
    final mail = widget.sent?.maskedEmail ?? 'your email';
    return AppPage(
      title: widget.firstTime ? 'Create password' : 'Reset password',
      body: PageScroll(children: [
        Form(
          key: _form,
          child: AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Enter the 6-digit code sent to $mail', style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text('It works for ${widget.sent?.validMinutes ?? 10} minutes.',
                  style: const TextStyle(color: AppColors.textSoft)),
              const SizedBox(height: 12),
              CodeField(controller: _code, validator: check.code),
              ResendButton(onResend: () => context.read<AuthProvider>().sendCode(widget.identifier)),
              const SizedBox(height: 8),
              AppField(
                label: 'New password',
                hint: 'At least 8 characters',
                icon: Icons.lock_outline,
                controller: _password,
                password: true,
                validator: check.newPassword,
              ),
              AppField(
                label: 'Confirm password',
                hint: 'Type it again',
                icon: Icons.lock_outline,
                controller: _again,
                password: true,
                validator: (v) => v == _password.text ? null : 'The passwords are not the same',
                onSubmitted: _save,
              ),
              AppButton('Save and log in', onPressed: _save),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// The backend allows one code per minute, so this counts down first.
class ResendButton extends StatefulWidget {
  const ResendButton({super.key, required this.onResend});

  final Future<void> Function() onResend;

  @override
  State<ResendButton> createState() => _ResendButtonState();
}

class _ResendButtonState extends State<ResendButton> {
  Timer? _timer;
  int _left = 60;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    _left = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _left--);
      if (_left <= 0) timer.cancel();
    });
  }

  Future<void> _resend() async {
    final ok = await runAction(context, widget.onResend, done: 'New code sent');
    if (ok && mounted) setState(_start);
  }

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          onPressed: _left > 0 ? null : _resend,
          child: Text(_left > 0 ? 'Resend code (${_left}s)' : 'Resend code'),
        ),
      );
}
