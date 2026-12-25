import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/format.dart';
import '../../config/routes.dart';
import '../../config/theme.dart';
import '../../models/society.dart';
import '../../providers/loaders.dart';
import '../../services/society_service.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/loader_views.dart';
import 'pdf_screen.dart';

class SocietyReviewScreen extends StatefulWidget {
  const SocietyReviewScreen({super.key, required this.id});

  final String id;

  @override
  State<SocietyReviewScreen> createState() => _SocietyReviewScreenState();
}

class _SocietyReviewScreenState extends State<SocietyReviewScreen> {
  late final _service = context.read<SocietyService>();
  late final _loader = DataLoader(() => _service.get(widget.id));
  final _reason = TextEditingController();

  @override
  void dispose() {
    _loader.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _approve(SocietyReview society) async {
    final yes = await confirm(context,
        title: 'Approve this society?',
        text: '${society.applicant?.fullName ?? 'The applicant'} becomes the admin of ${society.name}.',
        yes: 'Approve');
    if (!yes || !mounted) return;
    if (await runAction(context, () => _service.approve(widget.id), done: 'Society approved')) await _loader.load();
  }

  Future<void> _reject() async {
    final reason = _reason.text.trim();
    if (reason.isEmpty) return showMessage(context, 'Write the reason first', error: true);
    if (await runAction(context, () => _service.reject(widget.id, reason), done: 'Society rejected')) {
      await _loader.load();
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Society details',
        body: DataView(
          loader: _loader,
          builder: (context, SocietyReview s) => PageScroll(onRefresh: _loader.load, children: [
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text(s.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  ),
                  StatusChip(s.status),
                ]),
                const Divider(),
                InfoRow('Type', label(s.societyType)),
                InfoRow('Municipality and ward', '${s.municipality}, Ward ${s.wardNo}'),
                InfoRow('District', s.district),
                InfoRow('Province', s.province),
                InfoRow('Address', s.address),
                InfoRow('Registration no.', s.registrationNo),
                InfoRow('Requested on', day(s.requestedAt)),
                if (s.reviewedAt != null) InfoRow('Reviewed on', day(s.reviewedAt)),
                if (s.reviewRemarks != null) InfoRow('Reason', s.reviewRemarks),
              ]),
            ),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Applicant', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                InfoRow('Full name', s.applicant?.fullName),
                InfoRow('Phone number', s.applicant?.phone),
                InfoRow('Email', s.applicant?.email),
              ]),
            ),
            AppTile(
              icon: Icons.picture_as_pdf_outlined,
              title: 'Registration certificate',
              subtitle: 'Tap to view the PDF',
              onTap: () => openPage(context, PdfScreen(societyId: s.id)),
            ),
            if (s.status == 'PENDING')
              AppCard(
                child: Column(children: [
                  AppField(
                    label: 'Reason (needed only to reject)',
                    hint: 'What must be fixed?',
                    controller: _reason,
                    lines: 3,
                    maxLength: 500,
                  ),
                  Row(children: [
                    Expanded(child: AppButton('Reject', color: AppColors.dangerStrong, onPressed: _reject)),
                    const SizedBox(width: 12),
                    Expanded(child: AppButton('Approve', color: AppColors.success, onPressed: () => _approve(s))),
                  ]),
                ]),
              ),
          ]),
        ),
      );
}
