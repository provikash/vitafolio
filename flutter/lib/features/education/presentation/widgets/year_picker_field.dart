import 'package:flutter/material.dart';
import 'package:vitafolio/app/constants/app_spacing.dart';

/// Year / Calendar Picker Field component supporting Material 3 date & year selection.
class YearPickerField extends StatelessWidget {
  final String label;
  final String? value;
  final bool enabled;
  final String? errorText;
  final ValueChanged<String> onYearSelected;

  const YearPickerField({
    super.key,
    required this.label,
    required this.value,
    this.enabled = true,
    this.errorText,
    required this.onYearSelected,
  });

  Future<void> _showCalendarPicker(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final int currentYear = DateTime.now().year;
    final int parsedYear = int.tryParse(value ?? '') ?? currentYear;
    final DateTime initialDate = DateTime(parsedYear.clamp(1970, 2035), 1, 1);

    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1970, 1, 1),
      lastDate: DateTime(2035, 12, 31),
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Select $label',
    );

    if (selected != null) {
      onYearSelected(selected.year.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      label: 'Select $label',
      button: true,
      child: InkWell(
        onTap: enabled ? () => _showCalendarPicker(context) : null,
        borderRadius: BorderRadius.circular(AppSpacing.radiusTextField),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            enabled: enabled,
            errorText: errorText,
            prefixIcon: const Icon(Icons.calendar_today_outlined),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusTextField),
            ),
            filled: !enabled,
            fillColor: enabled ? null : colorScheme.surfaceContainerHigh,
          ),
          child: Text(
            value ?? (enabled ? 'Select Year' : 'Present'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: enabled
                  ? (value != null
                      ? colorScheme.onSurface
                      : colorScheme.onSurfaceVariant)
                  : colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
              fontWeight: !enabled ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}
