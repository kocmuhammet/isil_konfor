import 'package:flutter/material.dart';

import '../models/history_models.dart';
import '../utils/app_theme.dart';
import '../utils/tr_date.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final Color? color;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;

  const AppCard({
    super.key,
    required this.child,
    this.color,
    this.borderColor,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor ?? p.border),
      ),
      child: child,
    );
  }
}

class InfoNote extends StatelessWidget {
  final IconData icon;
  final String text;

  const InfoNote({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.primarySoft.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: p.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12, color: p.textPrimary, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class PeriodTabs extends StatelessWidget {
  final Period value;
  final ValueChanged<Period> onChanged;

  const PeriodTabs({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        for (final period in Period.values) ...[
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(period),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: value == period ? p.primary : p.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: value == period ? p.primary : p.border),
                ),
                alignment: Alignment.center,
                child: Text(
                  period.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: value == period ? Colors.white : p.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          if (period != Period.values.last) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class PeriodHeader extends StatelessWidget {
  final PeriodSel sel;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onPickDate;

  const PeriodHeader({
    super.key,
    required this.sel,
    required this.onPrev,
    required this.onNext,
    required this.onPickDate,
  });

  String _title() {
    if (sel.period == Period.day) return dayMonthWeekday(sel.anchor);
    return '${dayMonthShort(sel.start)} - ${dayMonthShort(sel.anchor)}';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final today = dateOnly(DateTime.now());
    final canNext = dateOnly(sel.anchor).isBefore(today);

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrev,
            icon: Icon(Icons.chevron_left, color: p.textPrimary),
          ),
          Expanded(
            child: InkWell(
              onTap: onPickDate,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  _title(),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.textPrimary),
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: canNext ? onNext : null,
            icon: Icon(
              Icons.chevron_right,
              color: canNext ? p.textPrimary : p.textSecondary.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }
}