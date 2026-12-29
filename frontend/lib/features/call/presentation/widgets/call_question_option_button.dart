import 'package:material_ui/material_ui.dart';
import 'package:teeq/core/design/app_animation_durations.dart';
import 'package:teeq/core/design/app_border_widths.dart';
import 'package:teeq/core/design/app_colors.dart';
import 'package:teeq/core/design/app_layout.dart';
import 'package:teeq/core/design/app_radius.dart';
import 'package:teeq/core/design/app_spacing.dart';
import 'package:teeq/core/design/app_text_styles.dart';

/// 통화 전 질문의 선택지 버튼. 고르면 연한 라임 배경과 강조색 테두리로 바뀐다(시안 `WDA/Modal/Choice`).
class CallQuestionOptionButton extends StatelessWidget {
  const CallQuestionOptionButton({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onPressed,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: AnimatedContainer(
          duration: AppAnimationDurations.fast,
          curve: Curves.easeOut,
          constraints: const BoxConstraints(
            minHeight: AppLayout.callChoiceButtonHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space16,
            vertical: AppSpacing.space14,
          ),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.accentSoft : AppColors.background,
            borderRadius: AppRadius.borderRadiusMd,
            border: Border.all(
              color: isSelected ? AppColors.accent : AppColors.borderSubtle,
              width: AppBorderWidths.regular,
            ),
          ),
          child: Text(label, style: AppTextStyles.body16SemiBold),
        ),
      ),
    );
  }
}
