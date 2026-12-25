import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/validators.dart' as check;
import '../../models/member.dart';
import '../../models/money.dart';
import '../../providers/loaders.dart';
import '../../services/api_client.dart';
import '../../services/fee_service.dart';
import '../../services/fund_service.dart';
import '../../services/household_service.dart';
import '../../services/payment_service.dart';
import '../../services/wait_all.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';
import 'funds_screen.dart';

/// Household -> open invoice -> fund -> amount. With [invoice], the first two are known.
class RecordPaymentScreen extends StatefulWidget {
  const RecordPaymentScreen({super.key, this.invoice});

  final Invoice? invoice;

  @override
  State<RecordPaymentScreen> createState() => _RecordPaymentScreenState();
}

class _RecordPaymentScreenState extends State<RecordPaymentScreen> {
  final _form = GlobalKey<FormState>();
  final _reference = TextEditingController();
  late final _amount =
      TextEditingController(text: widget.invoice == null ? '' : plainAmount(widget.invoice!.amountLeft));
  late final _loader = DataLoader<(List<Household>, List<Fund>)>(() async {
    final households = context.read<HouseholdService>();
    final (houses, funds) = await (
      widget.invoice == null ? households.all() : Future.value(<Household>[]),
      context.read<FundService>().funds(),
    ).waitAll;
    return (houses, funds.where((f) => f.active).toList());
  });

  late Invoice? _invoice = widget.invoice;
  String? _householdId;
  List<Invoice>? _invoices;
  bool _loadingInvoices = false;
  String? _fundId;
  String _method = 'CASH';

  @override
  void dispose() {
    _loader.dispose();
    _reference.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _chooseHousehold(String? id) async {
    if (id == null) return;
    setState(() {
      _householdId = id;
      _invoice = null;
      _invoices = null;
      _loadingInvoices = true;
    });
    try {
      final invoices = await context.read<FeeService>().openInvoicesOf(id);
      if (mounted && _householdId == id) setState(() => _invoices = invoices);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    }
    if (mounted && _householdId == id) setState(() => _loadingInvoices = false);
  }

  Future<void> _save(List<Fund> funds) async {
    if (!_form.currentState!.validate()) return;
    if (_invoice == null) return showMessage(context, 'Choose an invoice first', error: true);
    final service = context.read<PaymentService>();
    Payment? payment;
    final ok = await runAction(context, () async {
      payment = await service.record({
        'invoiceId': _invoice!.id,
        'fundId': _fundId ?? funds.first.id,
        'amount': num.parse(_amount.text.trim()),
        'method': _method,
        'transactionRef': _reference.text.trim(),
      });
    });
    if (!ok || !mounted) return;
    showMessage(context, 'Payment saved. Receipt ${payment!.receiptNo}');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Record payment',
        body: DataView(
          loader: _loader,
          builder: (context, data) {
            final (houses, funds) = data;
            if (funds.isEmpty) {
              return PageScroll(children: [MessageView(
                icon: Icons.account_balance_outlined,
                title: 'Add a fund first',
                text: 'The money of every payment goes into a fund.',
                actions: [
                  AppButton('Add fund', onPressed: () async {
                    await openPage(context, const FundFormScreen());
                    await _loader.load();
                  }),
                ],
              )]);
            }
            return PageScroll(children: [
              Form(
                key: _form,
                child: AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (widget.invoice != null) ...[
                      InfoRow('House', widget.invoice!.householdNo),
                      InfoRow('Invoice', widget.invoice!.feeName),
                      InfoRow('Left to pay', money(widget.invoice!.amountLeft)),
                      const SizedBox(height: 10),
                    ] else ...[
                      AppDropdown<String>(
                        label: 'Household',
                        value: _householdId,
                        items: [for (final h in houses) h.id],
                        text: (id) => houses.firstWhere((h) => h.id == id).title,
                        hint: houses.isEmpty ? 'No households yet' : 'Choose',
                        onChanged: _chooseHousehold,
                      ),
                      if (_loadingInvoices)
                        const Padding(
                            padding: EdgeInsets.only(bottom: 16), child: Center(child: CircularProgressIndicator())),
                      if (_invoices != null && _invoices!.isEmpty)
                        const Padding(
                            padding: EdgeInsets.only(bottom: 16), child: Text('This household has no open invoices.')),
                      if (_invoices != null && _invoices!.isNotEmpty)
                        AppDropdown<Invoice>(
                          label: 'Invoice',
                          value: _invoice,
                          items: _invoices!,
                          text: (i) => '${i.feeName}, ${day(i.periodStart)} - ${money(i.amountLeft)}',
                          onChanged: (v) => setState(() {
                            _invoice = v;
                            _amount.text = v == null ? '' : plainAmount(v.amountLeft);
                          }),
                        ),
                    ],
                    AppDropdown<String>(
                      label: 'Put the money in',
                      value: _fundId ?? funds.first.id,
                      items: [for (final f in funds) f.id],
                      text: (id) => funds.firstWhere((f) => f.id == id).name,
                      onChanged: (v) => setState(() => _fundId = v),
                    ),
                    AppField(
                      label: 'Amount (Rs.)',
                      controller: _amount,
                      keyboard: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) {
                        final error = check.amount(v);
                        if (error != null || _invoice == null) return error;
                        return double.parse(v!.trim()) > _invoice!.amountLeft
                            ? 'Only ${money(_invoice!.amountLeft)} is left'
                            : null;
                      },
                    ),
                    AppDropdown<String>(
                        label: 'Payment method',
                        value: _method,
                        items: paymentMethods,
                        text: label,
                        onChanged: (v) => setState(() => _method = v!)),
                    if (_method != 'CASH')
                      AppField(
                          label: 'Reference (optional)',
                          hint: 'Transaction or cheque number',
                          controller: _reference,
                          maxLength: 100),
                    AppButton('Save payment', onPressed: () => _save(funds)),
                  ]),
                ),
              ),
            ]);
          },
        ),
      );
}
