import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/theme.dart';
import '../../config/validators.dart' as check;
import '../../models/money.dart';
import '../../providers/auth_provider.dart';
import '../../providers/loaders.dart';
import '../../services/fund_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';
import 'funds_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String? _filter;
  late final _service = context.read<FundService>();
  late final _loader = ListLoader((page) => _service.transactions(
      type: _filter == 'PENDING' ? null : _filter, status: _filter == 'PENDING' ? 'PENDING' : null, page: page));

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _decide(MoneyTransaction item, {required bool approve}) async {
    final yes = await confirm(context,
        title: approve ? 'Approve this expense?' : 'Reject this expense?',
        text: '${item.description ?? label(item.category)}: ${money(item.amount)} from ${item.fundName}. '
            'This cannot be changed later.',
        yes: approve ? 'Approve' : 'Reject',
        danger: !approve);
    if (!yes || !mounted) return;
    final ok = await runAction(context, () => approve ? _service.approve(item.id) : _service.reject(item.id),
        done: approve ? 'Expense approved' : 'Expense rejected');
    if (ok) await _loader.refresh();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Transactions',
        body: Column(children: [
          FilterBar(
            values: const [null, 'PENDING', 'INCOME', 'EXPENSE'],
            selected: _filter,
            onChanged: (v) {
              setState(() => _filter = v);
              _loader.refresh(clear: true);
            },
          ),
          Expanded(
            child: PagedView(
              loader: _loader,
              emptyIcon: Icons.swap_vert,
              emptyTitle: 'No transactions found',
              itemBuilder: (context, item) => _card(item, context.watch<AuthProvider>().isAdmin),
            ),
          ),
        ]),
      );

  Widget _card(MoneyTransaction item, bool isAdmin) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Text(item.description ?? label(item.category),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 8),
            AmountText(item.amount, isIncome: item.isIncome),
          ]),
          const SizedBox(height: 4),
          Text(
            [
              day(item.date),
              label(item.category),
              item.fundName,
              if ((item.vendorName ?? '').isNotEmpty) item.vendorName!,
              if (item.recordedBy != null) 'by ${item.recordedBy}',
            ].join(' - '),
            style: const TextStyle(fontSize: 13, color: AppColors.textSoft),
          ),
          if (item.approvalStatus != 'APPROVED') ...[
            const SizedBox(height: 8),
            StatusChip(item.approvalStatus),
          ],
          if (item.approvalStatus == 'PENDING' && isAdmin) ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: AppButton('Reject',
                      outlined: true, color: AppColors.danger, onPressed: () => _decide(item, approve: false))),
              const SizedBox(width: 12),
              Expanded(
                  child: AppButton('Approve',
                      color: AppColors.success, onPressed: () => _decide(item, approve: true))),
            ]),
          ],
        ]),
      );
}

class ExpenseFormScreen extends StatefulWidget {
  const ExpenseFormScreen({super.key, required this.funds});

  final List<Fund> funds;

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _form = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _amount = TextEditingController();
  final _vendor = TextEditingController();
  late String? _fundId = widget.funds.firstOrNull?.id;
  String? _category;
  DateTime? _date = DateTime.now();

  @override
  void dispose() {
    _description.dispose();
    _amount.dispose();
    _vendor.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final service = context.read<FundService>();
    final isAdmin = context.read<AuthProvider>().isAdmin;
    final ok = await runAction(
      context,
      () => service.recordExpense({
        'fundId': _fundId,
        'category': _category,
        'amount': num.parse(_amount.text.trim()),
        'date': isoDay(_date!),
        'description': _description.text.trim(),
        'vendorName': _vendor.text.trim(),
      }),
      done: isAdmin ? 'Expense saved' : 'Expense sent to the admin for approval',
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Add expense',
        body: widget.funds.isEmpty
            ? const PageScroll(children: [
                MessageView(icon: Icons.savings_outlined, title: 'No active fund', text: 'Add a fund first.'),
              ])
            : PageScroll(children: [
                Form(
                  key: _form,
                  child: AppCard(
                    child: Column(children: [
                      AppField(
                          label: 'What was it for?',
                          hint: 'Water pump repair',
                          controller: _description,
                          validator: check.required,
                          maxLength: 255),
                      AppField(
                          label: 'Amount (Rs.)',
                          controller: _amount,
                          validator: check.amount,
                          keyboard: const TextInputType.numberWithOptions(decimal: true)),
                      AppDropdown<String>(
                          label: 'Category',
                          value: _category,
                          items: expenseCategories,
                          text: label,
                          onChanged: (v) => setState(() => _category = v)),
                      AppDropdown<String>(
                        label: 'Pay from',
                        value: _fundId,
                        items: [for (final f in widget.funds) f.id],
                        text: (id) {
                          final fund = widget.funds.firstWhere((f) => f.id == id);
                          return '${fund.name} - ${money(fund.balance)}';
                        },
                        onChanged: (v) => setState(() => _fundId = v),
                      ),
                      DateField(
                          label: 'Date',
                          value: _date,
                          last: DateTime.now(),
                          onChanged: (v) => setState(() => _date = v)),
                      AppField(label: 'Paid to (optional)', controller: _vendor, maxLength: 150),
                      AppButton('Save expense', onPressed: _save),
                    ]),
                  ),
                ),
              ]),
      );
}
