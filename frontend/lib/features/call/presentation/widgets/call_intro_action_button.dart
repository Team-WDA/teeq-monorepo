import 'package:material_ui/material_ui.dart';
import 'package:teeq/core/design/app_border_widths.dart';
import 'package:teeq/core/design/app_colors.dart';
import 'package:teeq/core/design/app_layout.dart';
import 'package:teeq/core/design/app_radius.dart';
import 'package:teeq/core/design/app_spacing.dart';
import 'package:teeq/core/design/app_text_styles.dart';
import 'package:teeq/core/ui/progress/button_loading_indicator.dart';

/// 통화 전 안내 창의 버튼 상태.
enum CallIntroActionButtonStatus {
  enabled,

  /// 이 버튼을 눌러 통화를 만드는 중. 글자 대신 스피너를 보인다.
  loading,

  /// 다른 버튼을 눌러 통화를 만드는 중. 흐리게 보인다.
  dimmed,
}

/// 통화 전 안내 창의 버튼. [isPrimary]이면 강조색 채움, 아니면 흰 바탕에 옅은 테두리다.
/// [status]가 enabled가 아니면 탭을 무시한다.
class CallIntroActionButton extends StatelessWidget {
  const CallIntroActionButton({
    super.key,
    required this.label,
    required this.isPrimary,
    required this.status,
    required this.onPressed,
  });

  static const double _dimmedOpacity = 0.4;

  final String label;
  final bool isPrimary;
  final CallIntroActionButtonStatus status;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isEnabled = status == CallIntroActionButtonStatus.enabled;
    final isLoading = status == CallIntroActionButtonStatus.loading;
    final tapCallback = isEnabled ? onPressed : null;
    return Semantics(
      button: true,
      enabled: isEnabled,
      label: isLoading ? buttonLoadingSemanticsLabel : label,
      onTap: tapCallback,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tapCallback,
        child: Opacity(
          opacity: status == CallIntroActionButtonStatus.dimmed
              ? _dimmedOpacity
              : 1,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppLayout.callChoiceButtonHeight,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space16,
              vertical: AppSpacing.space14,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isPrimary ? AppColors.accent : AppColors.background,
              borderRadius: AppRadius.borderRadiusMd,
              border: Border.all(
                color: isPrimary ? AppColors.accent : AppColors.borderSubtle,
                width: AppBorderWidths.regular,
              ),
            ),
            child: isLoading
                ? const ButtonLoadingIndicator(color: AppColors.textPrimary)
                : Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body16Bold,
                  ),
          ),
        ),
      ),
    );
  }
}
