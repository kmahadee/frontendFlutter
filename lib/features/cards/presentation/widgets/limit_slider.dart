import 'package:flutter/material.dart';
import 'package:vantedge/core/theme/app_text_styles.dart';

class LimitSlider extends StatelessWidget {
  final double value;
  final double min;
  final double max;
  final String label;
  final String unit;
  final ValueChanged<double>? onChanged;
  final int divisions;
  final bool enabled;

  const LimitSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.label,
    this.unit = '৳',
    this.onChanged,
    this.divisions = 100,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$unit ${value.toStringAsFixed(0)}',
                style: AppTextStyles.currencySmall.copyWith(
                  color: colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              '$unit ${min.toStringAsFixed(0)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            Expanded(
              child: Slider(
                value: value,
                min: min,
                max: max,
                divisions: divisions,
                onChanged: enabled ? onChanged : null,
                activeColor: colorScheme.primary,
                inactiveColor: colorScheme.surfaceContainerHighest,
              ),
            ),
            Text(
              '$unit ${max.toStringAsFixed(0)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        if (!enabled)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Only staff members can adjust credit limits',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.error,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
      ],
    );
  }
}

class LimitPresetChip extends StatelessWidget {
  final double value;
  final String label;
  final VoidCallback onTap;
  final bool isSelected;

  const LimitPresetChip({
    super.key,
    required this.value,
    required this.label,
    required this.onTap,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onTap(),
      backgroundColor: colorScheme.surfaceContainerHighest,
      selectedColor: colorScheme.primaryContainer,
      labelStyle: theme.textTheme.labelSmall?.copyWith(
        color: isSelected ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }
}