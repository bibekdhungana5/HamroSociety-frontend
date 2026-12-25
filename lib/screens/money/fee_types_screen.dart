import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/validators.dart' as check;
import '../../models/money.dart';
import '../../providers/loaders.dart';
import '../../services/fee_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';

class FeeTypesScreen extends StatefulWidget {
  const FeeTypesScreen({super.key});

  @override
  State<FeeTypesScreen> createState() => _FeeTypesScreenState();
}

class _FeeTypesScreenState extends State<FeeTypesScreen> {
  late final _loader = DataLoader(context.read<FeeService>().feeTypes);

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  Future<void> _open([FeeType? fee]) async {
    await openPage(context, FeeTypeFormScreen(fee: fee));
    await _loader.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Fee types',
        action: FilledButton.icon(onPressed: _open, icon: const Icon(Icons.add), label: const Text('Add')),
        body: DataView(
          loader: _loader,
          builder: (context, List<FeeType> fees) => PageScroll(onRefresh: _loader.load, children: [
            if (fees.isEmpty)
              const MessageView(
                  icon: Icons.request_quote_outlined,
                  title: 'No fee types yet',
                  text: 'Add one, then create invoices for all households.'),
            for (final fee in fees)
              AppTile(
                title: fee.name,
                subtitle: '${money(fee.amount)} - ${label(fee.frequency)}',
                trailing: StatusChip(fee.active ? 'ACTIVE' : 'INACTIVE'),
                onTap: () => _open(fee),
              ),
          ]),
        ),
      );
}

class FeeTypeFormScreen extends StatefulWidget {
  const FeeTypeFormScreen({super.key, this.fee});

  final FeeType? fee;

  @override
  State<FeeTypeFormScreen> createState() => _FeeTypeFormScreenState();
}

class _FeeTypeFormScreenState extends State<FeeTypeFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.fee?.name);
  late final _description = TextEditingController(text: widget.fee?.description);
  late final _amount = TextEditingController(text: widget.fee == null ? '' : plainAmount(widget.fee!.amount));
  late String _frequency = widget.fee?.frequency ?? 'MONTHLY';
  late bool _active = widget.fee?.active ?? true;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final service = context.read<FeeService>();
    final ok = await runAction(
      context,
      () => service.saveFeeType(widget.fee?.id, {
        'name': _name.text.trim(),
        'description': _description.text.trim(),
        'amount': num.parse(_amount.text.trim()),
        'frequency': _frequency,
        'active': _active,
      }),
      done: 'Fee type saved',
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: widget.fee == null ? 'Add fee type' : 'Edit fee type',
        body: PageScroll(children: [
          Form(
            key: _form,
            child: AppCard(
              child: Column(children: [
                AppField(
                    label: 'Fee name',
                    hint: 'Monthly maintenance',
                    controller: _name,
                    validator: check.required,
                    maxLength: 100),
                AppField(
                    label: 'Amount (Rs.)',
                    hint: '1500',
                    controller: _amount,
                    validator: check.amount,
                    keyboard: const TextInputType.numberWithOptions(decimal: true)),
                AppDropdown<String>(
                    label: 'How often',
                    value: _frequency,
                    items: feeFrequencies,
                    text: label,
                    onChanged: (v) => setState(() => _frequency = v!)),
                AppField(label: 'Description (optional)', controller: _description, lines: 2, maxLength: 255),
                if (widget.fee != null)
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
