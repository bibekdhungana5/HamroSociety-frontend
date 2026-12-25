import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/money.dart';
import '../../providers/loaders.dart';
import '../../services/fee_service.dart';
import '../../services/payment_service.dart';
import '../../services/wait_all.dart';
import '../../widgets/common.dart';
import '../../widgets/loader_views.dart';
import 'invoice_screen.dart';

/// Fees and receipts of the user's own household.
class MyPaymentsScreen extends StatefulWidget {
  const MyPaymentsScreen({super.key});

  @override
  State<MyPaymentsScreen> createState() => _MyPaymentsScreenState();
}

class _MyPaymentsScreenState extends State<MyPaymentsScreen> {
  int _tab = 0;
  late final _loader = DataLoader<(List<Invoice>, List<Payment>)>(
      () => (context.read<FeeService>().myInvoices(), context.read<PaymentService>().myPayments()).waitAll);

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Payments',
        subtitle: 'Fees of your household',
        body: DataView(
          loader: _loader,
          builder: (context, data) {
            final (invoices, payments) = data;
            final open = invoices.where((i) => i.isOpen).toList();
            final closed = invoices.where((i) => !i.isOpen).toList();
            final total = open.fold<double>(0, (sum, i) => sum + i.amountLeft);
            return PageScroll(onRefresh: _loader.load, children: [
              BalanceCard(title: 'Total due', value: money(total), icon: Icons.account_balance_wallet_outlined),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: 0, label: Text('Unpaid (${open.length})', maxLines: 1)),
                    ButtonSegment(value: 1, label: Text('Paid (${closed.length})', maxLines: 1)),
                    const ButtonSegment(value: 2, label: Text('Receipts', maxLines: 1)),
                  ],
                  selected: {_tab},
                  onSelectionChanged: (v) => setState(() => _tab = v.first),
                ),
              ),
              const SizedBox(height: 12),
              if (_tab == 2) ...[
                if (payments.isEmpty) const MessageView(icon: Icons.receipt_outlined, title: 'No receipts yet'),
                for (final payment in payments) PaymentTile(payment),
              ] else ...[
                if ((_tab == 0 ? open : closed).isEmpty)
                  MessageView(
                      icon: Icons.receipt_long_outlined,
                      title: _tab == 0 ? 'Nothing to pay' : 'No paid invoices yet'),
                for (final invoice in _tab == 0 ? open : closed) InvoiceCard(invoice, onClosed: _loader.load),
              ],
            ]);
          },
        ),
      );
}

class InvoiceCard extends StatelessWidget {
  const InvoiceCard(this.invoice, {super.key, this.showHouse = false, required this.onClosed});

  final Invoice invoice;
  final bool showHouse;
  final VoidCallback onClosed;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: () async {
          await openPage(context, InvoiceScreen(id: invoice.id));
          onClosed();
        },
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(invoice.feeName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
            StatusChip(invoice.status),
          ]),
          const SizedBox(height: 4),
          Text('${showHouse ? 'House ${invoice.householdNo} - ' : ''}From ${day(invoice.periodStart)}',
              style: const TextStyle(color: AppColors.textSoft)),
          const Divider(),
          Row(children: [
            Expanded(
                child: Text('Due ${day(invoice.dueDate)}', style: const TextStyle(color: AppColors.textSoft))),
            const SizedBox(width: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(money(invoice.isOpen ? invoice.amountLeft : invoice.amountDue),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ]),
      );
}

class PaymentTile extends StatelessWidget {
  const PaymentTile(this.payment, {super.key});

  final Payment payment;

  @override
  Widget build(BuildContext context) => AppTile(
        title: '${payment.feeName} - ${label(payment.method)}',
        subtitle: '${dayTime(payment.paidAt)}\nReceipt ${payment.receiptNo}'
            '${payment.receivedBy == null ? '' : '\nReceived by ${payment.receivedBy}'}',
        trailing: Text(money(payment.amount),
            style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w700)),
      );
}
