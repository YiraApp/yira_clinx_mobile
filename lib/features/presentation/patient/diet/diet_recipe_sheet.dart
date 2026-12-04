import 'package:flutter/material.dart';
import 'package:yiraclinics/core/widgets/ios_icons.dart';
import 'package:yiraclinics/features/data/data_sources/diet/diet_api_error.dart';
import 'package:yiraclinics/features/data/data_sources/diet/patient_diet_remote_data_source.dart';
import 'package:yiraclinics/features/data/models/diet/patient_diet_plan_model.dart';
import 'package:yiraclinics/features/presentation/doctor/diet/diet_food_image.dart';
import 'package:yiraclinics/features/presentation/patient/diet/diet_ui.dart';

/// Shown under every recipe: they are drafted by AI and then checked.
const String dietRecipeAiNote = "AI-drafted recipe. Follow your doctor's note if it differs.";

/// "10 min", "1 h 5 min".
String dietMinutesText(int minutes) {
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '$hours h' : '$hours h $rest min';
}

/// A plan food's details: the portion and its nutrition, the note for it,
/// and the recipe (loaded from the server; foods typed in by hand are found by name).
class DietRecipeSheet extends StatefulWidget {
  final TodayDietMealItem meal;
  final PatientDietRemoteDataSource dataSource;

  /// "Doctor's note", or "Your note" on a plan the patient made.
  final String noteLabel;

  const DietRecipeSheet({
    super.key,
    required this.meal,
    required this.dataSource,
    this.noteLabel = "Doctor's note",
  });

  static Future<void> show(
    BuildContext context, {
    required TodayDietMealItem meal,
    required PatientDietRemoteDataSource dataSource,
    String noteLabel = "Doctor's note",
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DietRecipeSheet(meal: meal, dataSource: dataSource, noteLabel: noteLabel),
    );
  }

  @override
  State<DietRecipeSheet> createState() => _DietRecipeSheetState();
}

enum _LoadState { loading, error, ready }

class _DietRecipeSheetState extends State<DietRecipeSheet> {
  _LoadState _state = _LoadState.loading;
  DietFoodRecipeView? _view;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_state != _LoadState.loading) {
      setState(() {
        _state = _LoadState.loading;
        _error = null;
      });
    }
    try {
      final view = await widget.dataSource.getFoodRecipe(foodItemId: widget.meal.foodItemId, name: widget.meal.foodName);
      if (!mounted) return;
      setState(() {
        _view = view;
        _state = _LoadState.ready;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _LoadState.error;
        _error = dietApiErrorMessage(e, "Couldn't load the recipe.");
      });
    }
  }

  String _fmt(double v) => v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final meal = widget.meal;
    final food = _view?.food;
    final weight = formatDietWeight(meal.weightAmount, meal.weightUnit);
    final portion = [formatDietPortion(meal.quantity, meal.unit), ?weight].join(' · ');
    final facts = food == null
        ? ''
        : [
            ?food.category,
            ?food.foodType,
            if ((food.servingSize ?? '').isNotEmpty) '1 serving = ${food.servingSize}',
          ].join(' · ');
    final note = (meal.notes ?? '').trim();

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, controller) => Container(
        decoration: BoxDecoration(
          color: DietUi.background(isDark),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: DietUi.line(isDark), borderRadius: BorderRadius.circular(2)),
            ),
            Expanded(
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  // The food and its portion
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DietFoodImage(
                        imageUrl: meal.imageUrl ?? food?.imageUrl,
                        category: meal.category ?? food?.category ?? '',
                        foodType: meal.foodType ?? food?.foodType ?? '',
                        size: 56,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(meal.foodName, softWrap: true, style: DietUi.text(16, FontWeight.w700, DietUi.strong(isDark), height: 1.3)),
                            const SizedBox(height: 2),
                            Text(portion, softWrap: true, style: DietUi.text(12.5, FontWeight.w500, DietUi.body(isDark))),
                            if (facts.isNotEmpty)
                              Text(facts, softWrap: true, style: DietUi.text(11, FontWeight.w400, DietUi.muted(isDark))),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(IosIcons.close_rounded, color: DietUi.muted(isDark)),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _label('THIS PORTION', isDark),
                  _nutrition(meal, isDark),
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _noteBox(note, isDark),
                  ],
                  const SizedBox(height: 18),
                  ..._recipeSection(isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text, bool isDark) => Padding(
        padding: const EdgeInsets.only(left: 2, bottom: 6),
        child: Text(text, style: DietUi.text(10.5, FontWeight.w700, DietUi.muted(isDark), spacing: 0.6)),
      );

  Widget _nutrition(TodayDietMealItem meal, bool isDark) {
    final kcal = meal.caloriesUnknown ? '—' : '${meal.caloriesEstimated ? '≈' : ''}${meal.effectiveCalories}';
    String grams(double? v) => v == null ? '—' : _fmt(v);
    final tiles = [
      ('Calories', kcal, meal.caloriesUnknown ? '' : ' kcal'),
      ('Protein', grams(meal.proteinG), meal.proteinG == null ? '' : ' g'),
      ('Carbs', grams(meal.carbsG), meal.carbsG == null ? '' : ' g'),
      ('Fat', grams(meal.fatG), meal.fatG == null ? '' : ' g'),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: DietUi.cardDecoration(isDark, radius: 14),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < tiles.length; i++) ...[
              if (i > 0) VerticalDivider(width: 1, thickness: 1, color: DietUi.line(isDark)),
              Expanded(
                child: Column(
                  children: [
                    Text(tiles[i].$1, style: DietUi.text(10.5, FontWeight.w500, DietUi.muted(isDark))),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: tiles[i].$2, style: DietUi.text(14, FontWeight.w700, DietUi.strong(isDark))),
                          TextSpan(text: tiles[i].$3, style: DietUi.text(10.5, FontWeight.w500, DietUi.muted(isDark))),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _noteBox(String note, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DietUi.blue.withValues(alpha: isDark ? 0.14 : 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: DietUi.blue.withValues(alpha: isDark ? 0.3 : 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(IosIcons.medical_services_outlined, size: 16, color: DietUi.blue),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${widget.noteLabel}: ', style: DietUi.text(12, FontWeight.w700, DietUi.blue)),
                  TextSpan(text: note, style: DietUi.text(12, FontWeight.w400, DietUi.body(isDark), height: 1.45)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageBox(bool isDark, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: DietUi.card(isDark),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: DietUi.line(isDark)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
  }

  List<Widget> _recipeSection(bool isDark) {
    switch (_state) {
      case _LoadState.loading:
        return [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: DietUi.blue)),
                const SizedBox(width: 10),
                Text('Loading the recipe…', style: DietUi.text(12.5, FontWeight.w500, DietUi.muted(isDark))),
              ],
            ),
          ),
        ];
      case _LoadState.error:
        return [
          _messageBox(isDark, [
            Icon(IosIcons.cloud_off_rounded, size: 24, color: DietUi.muted(isDark)),
            const SizedBox(height: 6),
            Text(
              _error ?? "Couldn't load the recipe.",
              textAlign: TextAlign.center,
              style: DietUi.text(12.5, FontWeight.w500, DietUi.body(isDark), height: 1.4),
            ),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: _load,
              icon: const Icon(IosIcons.refresh_rounded, size: 16),
              label: Text('Try again', style: DietUi.text(12.5, FontWeight.w700, DietUi.blue)),
            ),
          ]),
        ];
      case _LoadState.ready:
        final recipe = _view?.recipe;
        if (recipe == null) {
          return [
            _messageBox(isDark, [
              Icon(IosIcons.restaurant_menu_rounded, size: 24, color: DietUi.muted(isDark)),
              const SizedBox(height: 6),
              Text('No recipe for this food yet.', style: DietUi.text(12.5, FontWeight.w500, DietUi.body(isDark))),
            ]),
          ];
        }
        return _recipe(recipe, isDark);
    }
  }

  List<Widget> _recipe(DietRecipe recipe, bool isDark) {
    final times = [
      if ((recipe.prepMinutes ?? 0) > 0) 'Prep ${dietMinutesText(recipe.prepMinutes!)}',
      if ((recipe.cookMinutes ?? 0) > 0) 'Cook ${dietMinutesText(recipe.cookMinutes!)}',
    ].join(' · ');
    final name = recipe.recipeName.isNotEmpty ? recipe.recipeName : widget.meal.foodName;

    return [
      Row(
        children: [
          DietUi.iconBadge(IosIcons.restaurant_menu_rounded, DietUi.green, isDark, size: 36, iconSize: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, softWrap: true, style: DietUi.text(15, FontWeight.w700, DietUi.strong(isDark), height: 1.3)),
                if (times.isNotEmpty)
                  Row(
                    children: [
                      Icon(IosIcons.schedule_rounded, size: 12, color: DietUi.muted(isDark)),
                      const SizedBox(width: 4),
                      Flexible(child: Text(times, style: DietUi.text(11.5, FontWeight.w500, DietUi.muted(isDark)))),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
      if (recipe.ingredients.isNotEmpty) ...[
        const SizedBox(height: 14),
        _label('INGREDIENTS (1 SERVING)', isDark),
        Container(
          decoration: DietUi.cardDecoration(isDark, radius: 12),
          child: Column(
            children: [
              for (var i = 0; i < recipe.ingredients.length; i++) ...[
                if (i > 0) Divider(height: 1, color: DietUi.line(isDark)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          recipe.ingredients[i].item,
                          softWrap: true,
                          style: DietUi.text(12.5, FontWeight.w500, DietUi.strong(isDark), height: 1.35),
                        ),
                      ),
                      if (recipe.ingredients[i].amount.isNotEmpty) ...[
                        const SizedBox(width: 12),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 140),
                          child: Text(
                            recipe.ingredients[i].amount,
                            textAlign: TextAlign.right,
                            style: DietUi.text(11.5, FontWeight.w600, DietUi.body(isDark), height: 1.4),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
      if (recipe.steps.isNotEmpty) ...[
        const SizedBox(height: 14),
        _label('HOW TO MAKE IT', isDark),
        for (var i = 0; i < recipe.steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: DietUi.green.withValues(alpha: isDark ? 0.25 : 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: DietUi.text(11, FontWeight.w700, isDark ? const Color(0xFF6EE7B7) : const Color(0xFF047857)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(
                      recipe.steps[i],
                      softWrap: true,
                      style: DietUi.text(12.5, FontWeight.w400, DietUi.body(isDark), height: 1.45),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
      if ((recipe.tips ?? '').isNotEmpty) ...[
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: DietUi.amber.withValues(alpha: isDark ? 0.15 : 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: DietUi.amber.withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(IosIcons.lightbulb_outline_rounded, size: 16, color: DietUi.amber),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  recipe.tips!,
                  softWrap: true,
                  style: DietUi.text(12, FontWeight.w500, DietUi.body(isDark), height: 1.45),
                ),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 14),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(IosIcons.auto_awesome_rounded, size: 13, color: DietUi.hint(isDark)),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(dietRecipeAiNote, style: DietUi.text(11, FontWeight.w400, DietUi.muted(isDark), height: 1.4)),
          ),
        ],
      ),
    ];
  }
}
