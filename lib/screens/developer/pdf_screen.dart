import 'package:material_ui/material_ui.dart';
import 'package:pdfx/pdfx.dart';
import 'package:provider/provider.dart';

import '../../providers/loaders.dart';
import '../../services/society_service.dart';
import '../../widgets/common.dart';
import '../../widgets/loader_views.dart';

class PdfScreen extends StatefulWidget {
  const PdfScreen({super.key, required this.societyId});

  final String societyId;

  @override
  State<PdfScreen> createState() => _PdfScreenState();
}

class _PdfScreenState extends State<PdfScreen> {
  PdfControllerPinch? _controller;
  late final _loader = DataLoader(() async {
    final bytes = await context.read<SocietyService>().document(widget.societyId);
    _controller?.dispose();
    return _controller = PdfControllerPinch(document: PdfDocument.openData(bytes));
  });

  @override
  void dispose() {
    _loader.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Registration PDF',
        subtitle: 'Pinch to zoom',
        body: DataView(
          loader: _loader,
          builder: (context, controller) => PdfViewPinch(
            controller: controller,
            builders: PdfViewPinchBuilders<DefaultBuilderOptions>(
              options: const DefaultBuilderOptions(),
              documentLoaderBuilder: (_) => const Center(child: CircularProgressIndicator()),
              pageLoaderBuilder: (_) => const Center(child: CircularProgressIndicator()),
              errorBuilder: (_, _) => ErrorView(message: 'This PDF cannot be opened', onRetry: _loader.load),
            ),
          ),
        ),
      );
}
