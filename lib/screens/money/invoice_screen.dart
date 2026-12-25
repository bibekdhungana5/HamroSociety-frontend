import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/money.dart';
import '../../providers/auth_provider.dart';
import '../../providers/loaders.dart';
import '../../services/fee_service.dart';
import '../../services/payment_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';
import 'my_payments_screen.dart';
import 'record_payment_screen.dart';

class InvoiceScreen extends StatefulWidget {
  const InvoiceScreen({super.key, required this.id});

  final String id;

  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  late final _loader = DataLoader<(Invoice, List<Payment>)>(() async {
    final payments = context.read<PaymentService>();
    final isManager = context.read<AuthProvider>().isManager;
    final invoice = await context.read<FeeService>().invoice(widget.id);
    final all = isManager ? await payments.ofHousehold(invoice.householdId) : await payments.myPayments();
    return (invoice, all.where((p) => p.invoiceId == invoice.id).toList());
  });

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Invoice details',
        body: DataView(
          loader: _loader,
          builder: (context, data) {
            final (invoice, payments) = data;
            return PageScroll(onRefresh: _loader.load, children: [
              AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text(invoice.feeName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    ),
                    StatusChip(invoice.status),
                  ]),
                  const Divider(),
                  InfoRow('House', invoice.householdNo),
                  InfoRow('Period', '${day(invoice.periodStart)} to ${day(invoice.periodEnd)}'),
                  InfoRow('Due date', day(invoice.dueDate)),
                  InfoRow('Amount', money(invoice.amountDue)),
                  InfoRow('Paid', money(invoice.amountPaid)),
                  const Divider(),
                  Row(children: [
                    const Expanded(child: Text('Left to pay', style: TextStyle(fontWeight: FontWeight.w700))),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(money(invoice.amountLeft),
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.primary)),
                      ),
                    ),
                  ]),
                ]),
              ),
              if (invoice.isOpen && context.watch<AuthProvider>().isManager)
                AppButton('Record payment', icon: Icons.payments_outlined, onPressed: () async {
                  await openPage(context, RecordPaymentScreen(invoice: invoice));
                  await _loader.load();
                })
              else if (invoice.isOpen)
                const AppTile(
                    icon: Icons.info_outline,
                    title: 'How to pay',
                    subtitle: 'Pay your committee. They record it here and you get a receipt.'),
              const SectionTitle('Payment history'),
              if (payments.isEmpty) const MessageView(icon: Icons.receipt_outlined, title: 'No payments yet'),
              for (final payment in payments) PaymentTile(payment),
            ]);
          },
        ),
      );
}
