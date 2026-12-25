import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config/format.dart';
import '../config/theme.dart';

/// Shows a spinner and blocks a second tap while the work is running.
class AppButton extends StatefulWidget {
  const AppButton(this.text, {super.key, required this.onPressed, this.icon, this.outlined = false, this.color});

  final String text;
  final Future<void> Function()? onPressed;
  final IconData? icon;
  final bool outlined;
  final Color? color;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = _busy || widget.onPressed == null ? null : _run;
    final child = _busy
        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
        : Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
            if (widget.icon != null) ...[Icon(widget.icon, size: 20), const SizedBox(width: 8)],
            Flexible(child: Text(widget.text, textAlign: TextAlign.center)),
          ]);
    return SizedBox(
      width: double.infinity,
      child: widget.outlined
          ? OutlinedButton(
              style: widget.color == null ? null : OutlinedButton.styleFrom(foregroundColor: widget.color),
              onPressed: onPressed,
              child: child)
          : FilledButton(
              style: widget.color == null ? null : FilledButton.styleFrom(backgroundColor: widget.color),
              onPressed: onPressed,
              child: child),
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel({super.key, required this.text, required this.child});

  final String text;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          child,
        ]),
      );
}

class AppField extends StatefulWidget {
  const AppField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.icon,
    this.validator,
    this.keyboard,
    this.password = false,
    this.lines = 1,
    this.maxLength,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final IconData? icon;
  final String? Function(String?)? validator;
  final TextInputType? keyboard;
  final bool password;
  final int lines;
  final int? maxLength;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  late bool _hidden = widget.password;

  @override
  Widget build(BuildContext context) => FieldLabel(
        text: widget.label,
        child: TextFormField(
          controller: widget.controller,
          validator: widget.validator,
          keyboardType: widget.lines > 1 ? TextInputType.multiline : widget.keyboard,
          textInputAction: widget.lines > 1
              ? TextInputAction.newline
              : widget.onSubmitted != null
                  ? TextInputAction.done
                  : TextInputAction.next,
          obscureText: _hidden,
          autocorrect: !widget.password,
          enableSuggestions: !widget.password,
          minLines: widget.lines,
          maxLines: widget.lines,
          enabled: widget.enabled,
          inputFormatters: widget.maxLength == null ? null : [LengthLimitingTextInputFormatter(widget.maxLength)],
          onChanged: widget.onChanged,
          onFieldSubmitted: widget.onSubmitted == null ? null : (_) => widget.onSubmitted!(),
          decoration: InputDecoration(
            hintText: widget.hint,
            helperText: widget.helper,
            helperMaxLines: 2,
            prefixIcon: widget.icon == null ? null : Icon(widget.icon, size: 20),
            suffixIcon: widget.password
                ? IconButton(
                    tooltip: _hidden ? 'Show password' : 'Hide password',
                    icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _hidden = !_hidden),
                  )
                : null,
          ),
        ),
      );
}

/// Six digits from the email.
class CodeField extends StatelessWidget {
  const CodeField({super.key, required this.controller, required this.validator});

  final TextEditingController controller;
  final String? Function(String?) validator;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        autofillHints: const [AutofillHints.oneTimeCode],
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
        style: const TextStyle(fontSize: 24, letterSpacing: 12, fontWeight: FontWeight.w700),
        decoration: const InputDecoration(hintText: '------'),
      );
}

class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.text,
    required this.onChanged,
    this.hint,
    this.isRequired = true,
  });

  final String label;
  final T? value;
  final List<T> items;
  final String Function(T) text;
  final ValueChanged<T?> onChanged;
  final String? hint;
  final bool isRequired;

  @override
  Widget build(BuildContext context) => FieldLabel(
        text: label,
        child: DropdownButtonFormField<T>(
          key: ValueKey((value, items.length)),
          initialValue: value,
          isExpanded: true,
          hint: Text(hint ?? 'Choose'),
          items: [
            for (final item in items)
              DropdownMenuItem(value: item, child: Text(text(item), overflow: TextOverflow.ellipsis)),
          ],
          onChanged: onChanged,
          validator: (v) => isRequired && v == null ? 'Please choose one' : null,
        ),
      );
}

class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.withTime = false,
    this.first,
    this.last,
    this.isRequired = true,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final bool withTime;
  final DateTime? first;
  final DateTime? last;
  final bool isRequired;

  Future<void> _pick(BuildContext context) async {
    final from = first ?? DateTime(1900);
    final to = last ?? DateTime(2100);
    var start = value ?? DateTime.now();
    if (start.isBefore(from)) start = from;
    if (start.isAfter(to)) start = to;
    final date = await showDatePicker(context: context, initialDate: start, firstDate: from, lastDate: to);
    if (date == null || !context.mounted) return;
    if (!withTime) return onChanged(date);
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(start));
    if (time != null) onChanged(DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  @override
  Widget build(BuildContext context) => FieldLabel(
        text: label,
        child: FormField<DateTime>(
          key: ValueKey(value),
          initialValue: value,
          validator: (_) => isRequired && value == null ? 'Please choose a date' : null,
          builder: (field) => InkWell(
            borderRadius: BorderRadius.circular(AppSizes.radius),
            onTap: () => _pick(context),
            child: InputDecorator(
              decoration: InputDecoration(
                errorText: field.errorText,
                suffixIcon: value != null && !isRequired
                    ? IconButton(tooltip: 'Clear', icon: const Icon(Icons.close), onPressed: () => onChanged(null))
                    : const Icon(Icons.calendar_today_outlined, size: 20),
              ),
              child: Text(value == null ? 'Choose' : (withTime ? dayTime(value) : day(value)),
                  style: TextStyle(fontSize: 16, color: value == null ? AppColors.textSoft : AppColors.text)),
            ),
          ),
        ),
      );
}

/// Filter buttons in one scrolling row. null means "All".
class FilterBar extends StatelessWidget {
  const FilterBar({super.key, required this.values, required this.selected, required this.onChanged, this.allText = 'All'});

  final List<String?> values;
  final String? selected;
  final ValueChanged<String?> onChanged;
  final String allText;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 52,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.page),
          itemCount: values.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) => ChoiceChip(
            label: Text(values[i] == null ? allText : label(values[i])),
            selected: selected == values[i],
            showCheckmark: false,
            selectedColor: AppColors.primarySoft,
            backgroundColor: AppColors.card,
            side: const BorderSide(color: AppColors.border),
            onSelected: (_) => onChanged(values[i]),
          ),
        ),
      );
}

class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.hint, required this.onSearch});

  final String hint;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSizes.page, 4, AppSizes.page, 8),
        child: TextField(
          textInputAction: TextInputAction.search,
          onChanged: onSearch,
          decoration: InputDecoration(hintText: hint, prefixIcon: const Icon(Icons.search)),
        ),
      );
}
