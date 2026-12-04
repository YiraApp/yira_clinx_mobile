// OR choices in a diet plan ("Idli OR Dosa"): foods of the same day and meal
// slot with the same alternativeGroup are alternatives, of which the patient
// eats one. The same rules as the backend and the web (diet-alternatives.ts).
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:yiraclinics/features/data/models/diet/patient_diet_plan_model.dart' show DietGroupable;
import 'package:yiraclinics/features/presentation/patient/diet/diet_ui.dart';

/// The key of an OR choice ("1|breakfast|2"), or null for an ordinary food.
String? dietGroupKeyOf(int dayNumber, String mealSlot, int? alternativeGroup) {
  if (alternativeGroup == null || alternativeGroup <= 0) return null;
  return '$dayNumber|${mealSlot.trim().toLowerCase()}|$alternativeGroup';
}

/// The key of [item]'s OR choice, or null for an ordinary food.
String? dietGroupKey(DietGroupable item) => dietGroupKeyOf(item.dayNumber, item.mealSlot, item.alternativeGroup);

/// One line of a meal slot: an ordinary food, or an OR choice of two or more foods.
class DietSlotEntry<T> {
  /// The OR choice's key; null for an ordinary food.
  final String? groupKey;
  final List<T> options;

  DietSlotEntry(this.groupKey, this.options);

  /// True when the patient picks one of several foods.
  bool get isChoice => options.length > 1;
}

/// [items] as slot entries: the options of an OR choice kept together where
/// the first one was, every other food on its own. A "group" of one food is
/// an ordinary food.
List<DietSlotEntry<T>> dietSlotEntries<T extends DietGroupable>(Iterable<T> items) {
  final entries = <DietSlotEntry<T>>[];
  final byGroup = <String, DietSlotEntry<T>>{};
  for (final item in items) {
    final key = dietGroupKey(item);
    final existing = key == null ? null : byGroup[key];
    if (existing != null) {
      existing.options.add(item);
      continue;
    }
    final entry = DietSlotEntry<T>(key, [item]);
    entries.add(entry);
    if (key != null) byGroup[key] = entry;
  }
  return entries;
}

/// A total that may be a range because of OR choices: [min] takes the lowest
/// option of each choice, [max] the highest.
@immutable
class DietRange {
  final double min;
  final double max;

  const DietRange(this.min, this.max);

  static const DietRange zero = DietRange(0, 0);

  DietRange operator +(DietRange other) => DietRange(min + other.min, max + other.max);

  /// What is left after [value] is used up, never below 0 at either end.
  DietRange remainingAfter(num value) =>
      DietRange((min - value) < 0 ? 0 : min - value, (max - value) < 0 ? 0 : max - value);

  @override
  bool operator ==(Object other) => other is DietRange && other.min == min && other.max == max;

  @override
  int get hashCode => Object.hash(min, max);

  @override
  String toString() => 'DietRange($min, $max)';
}

/// [value] summed over [items]: ordinary foods plus the lowest and highest
/// option of each OR choice.
DietRange dietSumRange<T extends DietGroupable>(Iterable<T> items, num? Function(T item) value) {
  double min = 0;
  double max = 0;
  final groups = <String, List<double>>{};
  for (final item in items) {
    final v = (value(item) ?? 0).toDouble();
    final key = dietGroupKey(item);
    if (key == null) {
      min += v;
      max += v;
    } else {
      groups.putIfAbsent(key, () => []).add(v);
    }
  }
  for (final values in groups.values) {
    min += values.reduce((a, b) => a < b ? a : b);
    max += values.reduce((a, b) => a > b ? a : b);
  }
  return DietRange(min, max);
}

final NumberFormat _wholeNumber = NumberFormat('#,##0', 'en_US');

/// A whole number with thousands separators, e.g. "1,450".
String dietWholeNumber(num value) => _wholeNumber.format(value.round());

/// "1,450" or "1,450–1,620" (each end after [format]; whole numbers by default).
String dietRangeText(DietRange range, {String Function(double value)? format}) {
  final fmt = format ?? dietWholeNumber;
  final lo = fmt(range.min);
  final hi = fmt(range.max);
  return lo == hi ? hi : '$lo–$hi';
}

/// A group number not used yet in [dayNumber]'s [mealSlot].
int dietNextGroupNumber<T extends DietGroupable>(Iterable<T> items, int dayNumber, String mealSlot) {
  final slot = mealSlot.trim().toLowerCase();
  var highest = 0;
  for (final m in items) {
    if (m.dayNumber != dayNumber || m.mealSlot.trim().toLowerCase() != slot) continue;
    final group = m.alternativeGroup ?? 0;
    if (group > highest) highest = group;
  }
  return highest + 1;
}

/// Keys of OR choices left with a single food (e.g. after the other option
/// was removed); such a food is an ordinary food again.
Set<String> dietLoneGroupKeys<T extends DietGroupable>(Iterable<T> items) {
  final counts = <String, int>{};
  for (final m in items) {
    final key = dietGroupKey(m);
    if (key != null) counts[key] = (counts[key] ?? 0) + 1;
  }
  return {
    for (final e in counts.entries)
      if (e.value < 2) e.key,
  };
}

/// A soft violet box around the options of an OR choice, labelled
/// "Choose one", with "OR" between the options.
class DietChoiceBox extends StatelessWidget {
  final List<Widget> options;
  final bool isDark;
  final EdgeInsetsGeometry margin;
  final String label;

  const DietChoiceBox({
    super.key,
    required this.options,
    required this.isDark,
    this.margin = const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    this.label = 'Choose one',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: DietUi.violet.withValues(alpha: isDark ? 0.12 : 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: DietUi.violet.withValues(alpha: isDark ? 0.35 : 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
            child: Text(
              label.toUpperCase(),
              style: DietUi.text(10.5, FontWeight.w700, _violetText(isDark), spacing: 0.5),
            ),
          ),
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) DietOrDivider(isDark: isDark),
            options[i],
          ],
        ],
      ),
    );
  }
}

/// A thin violet line with "OR" in the middle, between two options.
class DietOrDivider extends StatelessWidget {
  final bool isDark;
  final EdgeInsetsGeometry padding;

  const DietOrDivider({super.key, required this.isDark, this.padding = const EdgeInsets.symmetric(horizontal: 14)});

  @override
  Widget build(BuildContext context) {
    final line = DietUi.violet.withValues(alpha: isDark ? 0.4 : 0.25);
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: line)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text('OR', style: DietUi.text(10.5, FontWeight.w700, _violetText(isDark), spacing: 0.4)),
          ),
          Expanded(child: Container(height: 1, color: line)),
        ],
      ),
    );
  }
}

Color _violetText(bool isDark) => isDark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9);
