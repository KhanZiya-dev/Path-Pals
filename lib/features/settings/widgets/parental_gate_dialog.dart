import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cartoon_button.dart';
import '../../../core/widgets/jungle_background.dart';
import '../../../core/widgets/wood_banner.dart';

/// Full-screen grown-ups gate matching `Gate.dc.html` from `Path Pals screens-project.zip`.
class ParentalGateDialog extends StatefulWidget {
  const ParentalGateDialog({super.key});

  static Future<bool> show(BuildContext context) async {
    final result = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: AppStrings.parentalGateTitle,
      pageBuilder: (_, _, _) => const ParentalGateDialog(),
    );
    return result ?? false;
  }

  @override
  State<ParentalGateDialog> createState() => _ParentalGateDialogState();
}

class _ParentalGateDialogState extends State<ParentalGateDialog> {
  late int _a;
  late int _b;
  late int _correct;
  late List<int> _options;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _generateQuestion();
  }

  void _generateQuestion() {
    final rng = math.Random();
    _a = 4 + rng.nextInt(6);
    _b = 3 + rng.nextInt(6);
    _correct = _a * _b;
    final choices = <int>{_correct};
    while (choices.length < 3) {
      final delta = (rng.nextInt(4) + 1) * (rng.nextBool() ? 1 : -1);
      final candidate = _correct + delta;
      if (candidate > 0) choices.add(candidate);
    }
    _options = choices.toList()..shuffle(rng);
  }

  void _selectAnswer(int answer) {
    if (answer == _correct) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _errorMessage = 'Try another one!';
        _generateQuestion();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      type: MaterialType.transparency,
      child: JungleBackground(
        showLeaves: true,
        showHill: true,
        hillTopFraction: 0.82,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(AppSizes.spaceMd),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0, constraints.maxHeight - 48),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SizedBox(height: AppSizes.spaceLg),
                      const WoodBanner(
                        title: AppStrings.parentalGateTitle,
                        fontSize: 40,
                        angle: -0.035,
                        padding: EdgeInsets.symmetric(
                          horizontal: 34,
                          vertical: 10,
                        ),
                      ),
                      const SizedBox(height: AppSizes.spaceMd),
                      Column(
                        children: [
                          Container(
                            width: double.infinity,
                            constraints: const BoxConstraints(minHeight: 118),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 20,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(22),
                                topRight: Radius.circular(28),
                                bottomRight: Radius.circular(24),
                                bottomLeft: Radius.circular(26),
                              ),
                              border: Border.all(
                                color: AppColors.outline,
                                width: 3,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.buttonShadow,
                                  offset: Offset(0, 6),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                'What is $_a × $_b?',
                                textAlign: TextAlign.center,
                                style: textTheme.headlineLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.outline,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSizes.spaceLg),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              for (final option in _options)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    child: CartoonButton(
                                      label: '$option',
                                      backgroundColor: AppColors.surface,
                                      foregroundColor: AppColors.outline,
                                      minHeight: 80,
                                      expandWidth: true,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 8,
                                      ),
                                      textStyle:
                                          textTheme.headlineLarge?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.outline,
                                      ),
                                      onPressed: () => _selectAnswer(option),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          if (_errorMessage != null) ...[
                            const SizedBox(height: AppSizes.spaceSm),
                            Text(
                              _errorMessage!,
                              style: textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.danger,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSizes.spaceLg),
                      SizedBox(
                        width: 170,
                        child: CartoonButton(
                          label: AppStrings.goBackLabel,
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.outline,
                          minHeight: 56,
                          expandWidth: true,
                          onPressed: () => Navigator.of(context).pop(false),
                        ),
                      ),
                      const SizedBox(height: AppSizes.spaceSm),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
