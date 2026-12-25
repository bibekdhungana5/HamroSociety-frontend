import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/routes.dart';
import '../../providers/loaders.dart';
import '../../services/fee_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';
import 'create_invoices_screen.dart';
import 'my_payments_screen.dart';

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  String? _status;
  late final _loader = ListLoader((page) => context.read<FeeService>().invoices(status: _status, page: page));

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Invoices',
        action: FilledButton.icon(
          onPressed: () async {
            await openPage(context, const CreateInvoicesScreen());
            await _loader.refresh();
          },
          icon: const Icon(Icons.add),
          label: const Text('Create'),
        ),
        body: Column(children: [
          FilterBar(
            values: const [null, 'UNPAID', 'OVERDUE', 'PARTIAL', 'PAID'],
            selected: _status,
            onChanged: (v) {
              setState(() => _status = v);
              _loader.refresh(clear: true);
            },
          ),
          Expanded(
            child: PagedView(
              loader: _loader,
              emptyIcon: Icons.receipt_long_outlined,
              emptyTitle: 'No invoices found',
              itemBuilder: (_, invoice) => InvoiceCard(invoice, showHouse: true, onClosed: _loader.refresh),
            ),
          ),
        ]),
      );
}
