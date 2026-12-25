import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../config/validators.dart' as check;
import '../../models/money.dart';
import '../../providers/auth_provider.dart';
import '../../providers/loaders.dart';
import '../../services/fund_service.dart';
import '../../services/wait_all.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';
import 'transactions_screen.dart';

/// Everyone sees the balance and totals. Managers also add funds and expenses.
class FundsScreen extends StatefulWidget {
  const FundsScreen({super.key});

  @override
  State<FundsScreen> createState() => _FundsScreenState();
}

class _FundsScreenState extends State<FundsScreen> {
  late final _loader = DataLoader<(List<Fund>, FundSummary)>(() {
    final service = context.read<FundService>();
    return (service.funds(), service.summary()).waitAll;
  });

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _open(Widget page) async {
    await openPage(context, page);
    await _loader.load();
  }

  @override
  Widget build(BuildContext context) {
    final isManager = context.watch<AuthProvider>().isManager;
    return AppPage(
      title: isManager ? 'Income and expenses' : 'Society funds',
      body: DataView(
        loader: _loader,
        builder: (context, data) {
          final (funds, summary) = data;
          return PageScroll(onRefresh: _loader.load, children: [
            BalanceCard(
                title: 'Total fund balance',
                value: money(summary.totalBalance),
                icon: Icons.account_balance_outlined),
            AppCard(
              child: Column(children: [
                InfoRow('Total income', money(summary.totalIncome)),
                InfoRow('Total expense', money(summary.totalExpense)),
              ]),
            ),
            if (isManager) ...[
              AppTile(
                  icon: Icons.add_circle_outline,
                  title: 'Add expense',
                  onTap: () => _open(ExpenseFormScreen(funds: funds.where((f) => f.active).toList()))),
              AppTile(
                  icon: Icons.swap_vert,
                  title: 'All transactions',
                  subtitle: 'See and approve expenses',
                  onTap: () => _open(const TransactionsScreen())),
            ],
            SectionTitle('Funds',
                action: isManager ? 'Add fund' : null, onAction: () => _open(const FundFormScreen())),
            if (funds.isEmpty) const MessageView(icon: Icons.savings_outlined, title: 'No funds yet'),
            for (final fund in funds)
              AppTile(
                title: fund.name,
                subtitle: [
                  if ((fund.description ?? '').isNotEmpty) fund.description!,
                  if (!fund.active) 'Not active',
                ].join(' - ').nullIfEmpty,
                trailing: Text(money(fund.balance), style: const TextStyle(fontWeight: FontWeight.w700)),
                onTap: isManager ? () => _open(FundFormScreen(fund: fund)) : null,
              ),
            if (summary.categories.isNotEmpty) const SectionTitle('By category'),
            for (final row in summary.categories)
              AppTile(
                title: label(row.category),
                subtitle: label(row.type),
                trailing: AmountText(row.total, isIncome: row.type == 'INCOME'),
              ),
          ]);
        },
      ),
    );
  }
}

extension on String {
  String? get nullIfEmpty => isEmpty ? null : this;
}

class AmountText extends StatelessWidget {
  const AmountText(this.amount, {super.key, required this.isIncome});

  final double amount;
  final bool isIncome;

  @override
  Widget build(BuildContext context) => Text('${isIncome ? '+' : '-'} ${money(amount)}',
      style: TextStyle(fontWeight: FontWeight.w700, color: isIncome ? AppColors.success : AppColors.danger));
}

class FundFormScreen extends StatefulWidget {
  const FundFormScreen({super.key, this.fund});

  final Fund? fund;

  @override
  State<FundFormScreen> createState() => _FundFormScreenState();
}

class _FundFormScreenState extends State<FundFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.fund?.name);
  late final _description = TextEditingController(text: widget.fund?.description);
  late bool _active = widget.fund?.active ?? true;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final service = context.read<FundService>();
    final name = _name.text.trim(), description = _description.text.trim();
    final ok = await runAction(
      context,
      () => widget.fund == null
          ? service.create(name, description)
          : service.update(widget.fund!.id, name, description, _active),
      done: 'Fund saved',
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: widget.fund == null ? 'Add fund' : 'Edit fund',
        body: PageScroll(children: [
          Form(
            key: _form,
            child: AppCard(
              child: Column(children: [
                AppField(
                    label: 'Fund name',
                    hint: 'Maintenance fund',
                    controller: _name,
                    validator: check.required,
                    maxLength: 100),
                AppField(label: 'Description (optional)', controller: _description, lines: 2, maxLength: 255),
                if (widget.fund != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Active'),
                    value: _active,
                    onChanged: (v) => setState(() => _active = v),
                  ),
                AppButton('Save', onPressed: _save),
              ]),
            ),
          ),
        ]),
      );
}
