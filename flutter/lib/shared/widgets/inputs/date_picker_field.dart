import 'package:flutter/material.dart';
import 'package:vitafolio/shared/widgets/inputs/app_text_field.dart';

/// A premium Material 3 Date Picker field.
class DatePickerField extends StatelessWidget {
  final String label;
  final String? initialValue;
  final ValueChanged<String> onChanged;

  const DatePickerField({
    super.key,
    required this.label,
    required this.onChanged,
    this.initialValue,
  });

  Future<void> _openCalendar(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final parsed = initialValue != null ? DateTime.tryParse(initialValue!) : null;
    final selected = await showDatePicker(
      context: context,
      initialDate: parsed ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );

    if (selected != null) {
      final value =
          '${selected.year}-${selected.month.toString().padLeft(2, '0')}-${selected.day.toString().padLeft(2, '0')}';
      onChanged(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      label: label,
      hintText: 'Select date',
      initialValue: initialValue,
      readOnly: true,
      suffixIcon: IconButton(
        icon: const Icon(Icons.calendar_month_outlined),
        onPressed: () => _openCalendar(context),
      ),
      onTap: () => _openCalendar(context),
    );
  }
}
