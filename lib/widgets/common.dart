import 'package:material_ui/material_ui.dart';

import '../config/format.dart';
import '../config/theme.dart';
import '../services/api_client.dart';

/// Screen with the back button, title and safe scrolling from the design.
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.title, this.subtitle, required this.body, this.action, this.bottom});

  final String title;
  final String? subtitle;
  final Widget body;
  final Widget? action;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSizes.page, 12, AppSizes.page, 8),
              child: Row(children: [
                if (Navigator.of(context).canPop()) ...[
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back),
                    style: IconButton.styleFrom(
                      fixedSize: const Size(48, 48),
                      backgroundColor: AppColors.card,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radius)),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                    if (subtitle != null)
                      Text(subtitle!, style: const TextStyle(fontSize: 13, color: AppColors.textSoft)),
                  ]),
                ),
                if (action != null) ...[const SizedBox(width: 8), action!],
              ]),
            ),
            Expanded(child: body),
            if (bottom != null) Padding(padding: const EdgeInsets.all(AppSizes.page), child: bottom),
          ]),
        ),
      );
}

/// Scrolls when the keyboard is open, so nothing overflows.
class PageScroll extends StatelessWidget {
  const PageScroll({super.key, required this.children, this.onRefresh});

  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppSizes.page, 8, AppSizes.page, 24),
      children: children,
    );
    return onRefresh == null ? list : RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap, this.color = AppColors.card, this.borderColor});

  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSizes.gap),
        child: Material(
          color: color,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radius),
            side: BorderSide(color: borderColor ?? (color == AppColors.card ? AppColors.border : color)),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: const EdgeInsets.all(16), child: SizedBox(width: double.infinity, child: child)),
          ),
        ),
      );
}

/// A row in a list: title, small text under it, and something on the right.
class AppTile extends StatelessWidget {
  const AppTile({super.key, required this.title, this.subtitle, this.icon, this.trailing, this.onTap, this.color});

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: onTap,
        child: Row(children: [
          if (icon != null) ...[Icon(icon, color: color ?? AppColors.primary, size: 22), const SizedBox(width: 12)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color)),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(subtitle!, style: const TextStyle(fontSize: 13, color: AppColors.textSoft)),
                ),
            ]),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            ConstrainedBox(constraints: const BoxConstraints(maxWidth: 130), child: trailing!),
          ],
          if (trailing == null && onTap != null) const Icon(Icons.chevron_right, color: AppColors.textSoft),
        ]),
      );
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key, this.text});

  final String status;
  final String? text;

  static const _good = {'ACTIVE', 'PAID', 'APPROVED', 'RESOLVED', 'COMPLETED', 'PUBLISHED', 'VOTING_OPEN', 'COMMITTEE'};
  static const _bad = {'OVERDUE', 'REJECTED', 'CRITICAL', 'HIGH', 'URGENT', 'SUSPENDED', 'FAILED'};
  static const _info = {'PENDING', 'IN_PROGRESS', 'PARTIAL', 'UNPAID', 'OPEN', 'ADMIN', 'WARNING', 'DEVELOPER'};

  @override
  Widget build(BuildContext context) {
    final (back, front) = _good.contains(status)
        ? (AppColors.successSoft, AppColors.success)
        : _bad.contains(status)
            ? (AppColors.dangerSoft, AppColors.danger)
            : _info.contains(status)
                ? (AppColors.primarySoft, AppColors.primary)
                : (AppColors.neutralSoft, AppColors.textSoft);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: back, borderRadius: BorderRadius.circular(20)),
      child: Text(text ?? label(status), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: front)),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 44,
        child: Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ]),
      );
}

class InfoRow extends StatelessWidget {
  const InfoRow(this.name, this.value, {super.key});

  final String name;
  final String? value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 2, child: Text(name, style: const TextStyle(color: AppColors.textSoft))),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text((value ?? '').isEmpty ? '-' : value!,
                textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ]),
      );
}

/// Blue card with a big amount.
class BalanceCard extends StatelessWidget {
  const BalanceCard({super.key, required this.title, required this.value, this.icon});

  final String title;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => AppCard(
        color: AppColors.primary,
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(color: Colors.white)),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value,
                    style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
          if (icon != null) Icon(icon, color: Colors.white, size: 30),
        ]),
      );
}

/// Round icon, title and text in the middle: empty, error, waiting, approved...
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.text,
    this.color = AppColors.primary,
    this.background = AppColors.primarySoft,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final String? text;
  final Color color;
  final Color background;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(radius: 32, backgroundColor: background, child: Icon(icon, color: color, size: 30)),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
          if (text != null) ...[
            const SizedBox(height: 8),
            Text(text!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSoft, height: 1.4)),
          ],
          for (final action in actions)
            Padding(padding: const EdgeInsets.only(top: 12), child: SizedBox(width: double.infinity, child: action)),
        ]),
      );
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          child: MessageView(
            icon: Icons.cloud_off_outlined,
            title: 'Could not load',
            text: message,
            color: AppColors.danger,
            background: AppColors.dangerSoft,
            actions: [FilledButton(onPressed: onRetry, child: const Text('Try again'))],
          ),
        ),
      );
}

void showMessage(BuildContext context, String text, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), backgroundColor: error ? AppColors.danger : AppColors.success));
}

/// Runs a call to the backend. Shows its error, and returns true only when it worked.
Future<bool> runAction(BuildContext context, Future<void> Function() action, {String? done}) async {
  try {
    await action();
    if (context.mounted && done != null) showMessage(context, done);
    return true;
  } on ApiException catch (e) {
    if (context.mounted) showMessage(context, e.message, error: true);
    return false;
  }
}

Future<bool> confirm(BuildContext context,
    {required String title, required String text, required String yes, bool danger = false}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: AppColors.dangerStrong) : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return answer ?? false;
}
