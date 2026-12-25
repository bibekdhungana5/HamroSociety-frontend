import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/theme.dart';
import '../../config/validators.dart' as check;
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../services/society_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../auth/set_password_screen.dart' show ResendButton;

/// Your details -> society details -> PDF. A logged in user starts at society details.
class RegisterSocietyScreen extends StatefulWidget {
  const RegisterSocietyScreen({super.key, this.societyName = ''});

  final String societyName;

  @override
  State<RegisterSocietyScreen> createState() => _RegisterSocietyScreenState();
}

class _RegisterSocietyScreenState extends State<RegisterSocietyScreen> {
  static const _maxPdf = 5 * 1024 * 1024;

  final _personForm = GlobalKey<FormState>();
  final _societyForm = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _again = TextEditingController();
  final _code = TextEditingController();
  late final _name = TextEditingController(text: widget.societyName);
  final _registrationNo = TextEditingController();
  final _province = TextEditingController();
  final _district = TextEditingController();
  final _municipality = TextEditingController();
  final _ward = TextEditingController();
  final _address = TextEditingController();

  late final bool _loggedIn = context.read<AuthProvider>().status == AuthStatus.loggedIn;
  late int _step = _loggedIn ? 1 : 0;
  String? _type;
  String? _codeSentTo;
  bool _codeStep = false;
  Uint8List? _pdf;
  String _pdfName = '';
  bool _done = false;

  @override
  void dispose() {
    for (final c in [
      _fullName, _phone, _email, _password, _again, _code, _name, //
      _registrationNo, _province, _district, _municipality, _ward, _address,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _sendCode() async {
    final sent = await context.read<SocietyService>().sendCode(_phone.text, _email.text);
    if (mounted) setState(() => _codeSentTo = sent.maskedEmail);
  }

  Future<void> _nextFromPerson() async {
    if (!_personForm.currentState!.validate()) return;
    if (_codeStep) return setState(() => _step = 1);
    try {
      await _sendCode();
      if (mounted) setState(() => _codeStep = true);
    } on ApiException catch (e) {
      if (!mounted) return;
      showMessage(context, e.message, error: true);
      if (e.status == 429) setState(() => _codeStep = true); // the last code still works
    }
  }

  Future<void> _choosePdf() async {
    final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['pdf']);
    if (file == null) return;
    final size = await file.length();
    if (size != null && size > _maxPdf) {
      if (mounted) showMessage(context, 'The PDF can be at most 5 MB', error: true);
      return;
    }
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    if (bytes.length > _maxPdf) return showMessage(context, 'The PDF can be at most 5 MB', error: true);
    setState(() {
      _pdf = bytes;
      _pdfName = file.name;
    });
  }

  Future<void> _submit() async {
    final service = context.read<SocietyService>();
    final society = {
      'name': _name.text.trim(),
      'societyType': _type!,
      'registrationNo': _registrationNo.text.trim(),
      'province': _province.text.trim(),
      'district': _district.text.trim(),
      'municipality': _municipality.text.trim(),
      'wardNo': _ward.text.trim(),
      'address': _address.text.trim(),
    };
    try {
      if (_loggedIn) {
        await service.registerMine(society: society, pdf: _pdf!, fileName: _pdfName);
      } else {
        await service.register(
          person: {
            'fullName': _fullName.text.trim(),
            'phone': _phone.text,
            'email': _email.text,
            'code': _code.text,
            'password': _password.text,
          },
          society: society,
          pdf: _pdf!,
          fileName: _pdfName,
        );
      }
      if (mounted) setState(() => _done = true);
    } on ApiException catch (e) {
      if (!mounted) return;
      showMessage(context, e.message, error: true);
      // The code is checked only now, so go back to where it can be fixed
      if (!_loggedIn && e.message.toLowerCase().contains('code')) setState(() => _step = 0);
    }
  }

  void _back() {
    if (_done || _step == (_loggedIn ? 1 : 0)) return Navigator.pop(context, _done);
    setState(() => _step--);
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['Register a new society', 'Society information', 'Upload certificate'];
    const names = ['Your details', 'Society details', 'Document'];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _back();
      },
      child: _done
          ? _sent()
          : AppPage(
              title: titles[_step],
              subtitle: 'Step ${_step + 1} of 3 - ${names[_step]}',
              body: Column(children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.page, vertical: 6),
                  child: Row(children: [
                    for (var i = 0; i < 3; i++)
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                          height: 5,
                          decoration: BoxDecoration(
                            color: i <= _step ? AppColors.primary : AppColors.border,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                  ]),
                ),
                Expanded(
                  child: PageScroll(
                    key: ValueKey(_step),
                    children: [AppCard(child: [_person, _society, _document][_step]())],
                  ),
                ),
              ]),
            ),
    );
  }

  Widget _person() => Form(
        key: _personForm,
        child: Column(children: [
          AppField(label: 'Full name', controller: _fullName, validator: check.required, maxLength: 150),
          AppField(
            label: 'Phone number',
            hint: '9841234567',
            controller: _phone,
            validator: check.phone,
            keyboard: TextInputType.phone,
            onChanged: (_) => _resetCode(),
          ),
          AppField(
            label: 'Email',
            hint: 'name@gmail.com',
            helper: 'We send the code and the result here',
            controller: _email,
            validator: check.email,
            keyboard: TextInputType.emailAddress,
            onChanged: (_) => _resetCode(),
          ),
          AppField(
            label: 'Create password',
            hint: 'At least 8 characters',
            controller: _password,
            password: true,
            validator: check.newPassword,
          ),
          AppField(
            label: 'Confirm password',
            controller: _again,
            password: true,
            validator: (v) => v == _password.text ? null : 'The passwords are not the same',
          ),
          if (_codeStep) ...[
            FieldLabel(
              text: 'Code sent to ${_codeSentTo ?? 'your email'}',
              child: Column(children: [
                CodeField(controller: _code, validator: check.code),
                ResendButton(onResend: _sendCode),
              ]),
            ),
          ],
          AppButton(_codeStep ? 'Next: Society details' : 'Send code to my email', onPressed: _nextFromPerson),
        ]),
      );

  /// The code belongs to one email, so a changed email or phone needs a new one.
  void _resetCode() {
    if (!_codeStep) return;
    _code.clear();
    setState(() => _codeStep = false);
  }

  Widget _society() => Form(
        key: _societyForm,
        child: Column(children: [
          AppField(label: 'Society name', controller: _name, validator: check.required, maxLength: 200),
          AppDropdown<String>(
            label: 'Type',
            value: _type,
            items: const ['RESIDENTIAL_SOCIETY', 'TOL_DEVELOPMENT_ORG'],
            text: label,
            onChanged: (v) => setState(() => _type = v),
          ),
          AppField(label: 'Province', hint: 'Bagmati', controller: _province, validator: check.required, maxLength: 60),
          AppField(label: 'District', hint: 'Lalitpur', controller: _district, validator: check.required, maxLength: 60),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              flex: 2,
              child: AppField(
                  label: 'Municipality', controller: _municipality, validator: check.required, maxLength: 100),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppField(
                label: 'Ward',
                hint: '16',
                controller: _ward,
                keyboard: TextInputType.number,
                validator: (v) {
                  final ward = int.tryParse((v ?? '').trim());
                  return ward == null || ward < 1 || ward > 33 ? '1 to 33' : null;
                },
              ),
            ),
          ]),
          AppField(label: 'Address (optional)', controller: _address, maxLength: 255),
          AppField(label: 'Registration number (optional)', controller: _registrationNo, maxLength: 60),
          AppButton('Next: Upload document', onPressed: () async {
            if (_societyForm.currentState!.validate()) setState(() => _step = 2);
          }),
        ]),
      );

  Widget _document() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Society registration certificate (PDF)', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Text('The developer checks it before approval. Maximum 5 MB.',
            style: TextStyle(color: AppColors.textSoft)),
        const SizedBox(height: 14),
        InkWell(
          onTap: () => runAction(context, _choosePdf),
          borderRadius: BorderRadius.circular(AppSizes.radius),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppSizes.radius),
              border: Border.all(color: AppColors.primary),
            ),
            child: const Column(children: [
              Icon(Icons.upload_file_outlined, size: 34, color: AppColors.primary),
              SizedBox(height: 8),
              Text('Tap to choose PDF file',
                  style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        if (_pdf != null)
          AppCard(
            color: AppColors.successSoft,
            child: Row(children: [
              const Icon(Icons.picture_as_pdf_outlined, color: AppColors.success),
              const SizedBox(width: 10),
              Expanded(child: Text(_pdfName, maxLines: 2, overflow: TextOverflow.ellipsis)),
              IconButton(
                  tooltip: 'Remove file', onPressed: () => setState(() => _pdf = null), icon: const Icon(Icons.close)),
            ]),
          ),
        AppButton('Submit for approval', onPressed: _pdf == null ? null : _submit),
      ]);

  Widget _sent() => Scaffold(
        body: SafeArea(
          child: PageScroll(children: [
            const SizedBox(height: 40),
            AppCard(
              child: MessageView(
                icon: Icons.hourglass_top,
                title: 'Waiting for approval',
                text: 'We are checking your registration certificate. You will get an email after the review.',
                actions: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(_loggedIn ? 'Back' : 'Back to login'),
                  ),
                ],
              ),
            ),
            AppCard(
              child: Column(children: [
                InfoRow('Society', _name.text.trim()),
                InfoRow('Type', label(_type)),
                InfoRow('Location', '${_municipality.text.trim()}, Ward ${_ward.text.trim()}'),
                InfoRow('Document', _pdfName),
              ]),
            ),
          ]),
        ),
      );
}
