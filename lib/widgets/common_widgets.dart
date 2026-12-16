import 'package:flutter/material.dart';

import '../models/history_models.dart';
import '../utils/app_theme.dart';
import '../utils/tr_date.dart';

/// Tema uyumlu standart kart (24px yuvarlatılmış Dinamik Termal Atmosfer stili).
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? p.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor ?? p.border),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: child,
    );
  }
}

/// Gün / Hafta / Ay seçici.
class PeriodTabs extends StatelessWidget {
  final Period value;
  final ValueChanged<Period> onChanged;

  const PeriodTabs({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.border.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        children: [
          for (final per in Period.values)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(per),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: per == value ? p.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Text(
                    per.label,
                    style: TextStyle(
                      fontWeight: per == value ? FontWeight.bold : FontWeight.w500,
                      color: per == value
                          ? (isDark ? const Color(0xFF042F2E) : Colors.white)
                          : p.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String periodRangeText(PeriodSel sel) {
  final s = sel.start;
  final e = sel.anchor;
  if (sel.period == Period.day) return '${e.day} ${trMonths[e.month - 1]} ${e.year}';
  if (s.year == e.year) {
    return '${s.day} ${trMonths[s.month - 1]} – ${e.day} ${trMonths[e.month - 1]} ${e.year}';
  }
  return '${s.day} ${trMonths[s.month - 1]} ${s.year} – ${e.day} ${trMonths[e.month - 1]} ${e.year}';
}

String periodSubtitle(PeriodSel sel) {
  switch (sel.period) {
    case Period.day:
      return sel.isCurrent ? 'Bugün' : trDays[sel.anchor.weekday - 1];
    case Period.week:
      return sel.isCurrent ? 'Son 7 gün' : '7 günlük dönem';
    case Period.month:
      return sel.isCurrent ? 'Son 30 gün' : '30 günlük dönem';
  }
}

/// Tarih aralığı + önceki/sonraki dönem okları + takvim.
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

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        InkWell(
          onTap: onPickDate,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Icon(Icons.calendar_month, color: p.primary, size: 26),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                periodRangeText(sel),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: p.textPrimary,
                ),
              ),
              Text(
                periodSubtitle(sel),
                style: TextStyle(fontSize: 12, color: p.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _ArrowButton(icon: Icons.chevron_left, onTap: onPrev),
        const SizedBox(width: 8),
        _ArrowButton(icon: Icons.chevron_right, onTap: sel.isCurrent ? null : onNext),
      ],
    );
  }
}

class _ArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _ArrowButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: p.border),
        ),
        child: Icon(icon, size: 22, color: enabled ? p.textPrimary : p.border),
      ),
    );
  }
}

/// Bilgi / uyarı notu satırı.
class InfoNote extends StatelessWidget {
  final IconData icon;
  final String text;

  const InfoNote({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.primarySoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: p.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12, color: p.textPrimary, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}