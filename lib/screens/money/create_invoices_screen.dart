import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/money.dart';
import '../../providers/loaders.dart';
import '../../services/fee_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';
import 'fee_types_screen.dart';

/// Makes one invoice for every active household.
class CreateInvoicesScreen extends StatefulWidget {
  const CreateInvoicesScreen({super.key, this.feeTypeId});

  final String? feeTypeId;

  @override
  State<CreateInvoicesScreen> createState() => _CreateInvoicesScreenState();
}

class _CreateInvoicesScreenState extends State<CreateInvoicesScreen> {
  final _form = GlobalKey<FormState>();
  late final _loader = DataLoader(
      () async => (await context.read<FeeService>().feeTypes()).where((fee) => fee.active).toList());
  late String? _feeId = widget.feeTypeId;
  DateTime? _start = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _due;

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (!_form.currentState!.validate()) return;
    final service = context.read<FeeService>();
    var created = 0, skipped = 0;
    final ok = await runAction(
        context, () async => (created, skipped) = await service.createInvoices(_feeId!, _start!, _due!));
    if (!ok || !mounted) return;
    showMessage(context, '$created invoices created${skipped > 0 ? ', $skipped already had one' : ''}');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Create invoices',
        body: DataView(
          loader: _loader,
          builder: (context, List<FeeType> fees) => fees.isEmpty
              ? PageScroll(children: [MessageView(
                  icon: Icons.request_quote_outlined,
                  title: 'Add a fee type first',
                  text: 'For example: Monthly maintenance, Rs. 1,500.',
                  actions: [
                    AppButton('Add fee type', onPressed: () async {
                      await openPage(context, const FeeTypeFormScreen());
                      await _loader.load();
                    }),
                  ],
                )])
              : PageScroll(children: [
                  Form(
                    key: _form,
                    child: AppCard(
                      child: Column(children: [
                        AppDropdown<String>(
                          label: 'Fee',
                          value: fees.any((f) => f.id == _feeId) ? _feeId : null,
                          items: [for (final f in fees) f.id],
                          text: (id) {
                            final fee = fees.firstWhere((f) => f.id == id);
                            return '${fee.name} - ${money(fee.amount)}';
                          },
                          onChanged: (v) => setState(() => _feeId = v),
                        ),
                        DateField(
                            label: 'Period starts',
                            value: _start,
                            onChanged: (v) => setState(() {
                                  _start = v;
                                  if (_due != null && v != null && _due!.isBefore(v)) _due = null;
                                })),
                        DateField(
                            label: 'Due date',
                            value: _due,
                            first: _start,
                            onChanged: (v) => setState(() => _due = v)),
                        const AppCard(
                          color: AppColors.neutralSoft,
                          child: Text('Every active household gets one invoice. '
                              'Households that already have it are skipped.'),
                        ),
                        AppButton('Create invoices', onPressed: _create),
                      ]),
                    ),
                  ),
                ]),
        ),
      );
}
