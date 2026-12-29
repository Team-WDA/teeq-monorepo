import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teeq/core/design/app_assets.dart';
import 'package:teeq/core/design/app_border_widths.dart';
import 'package:teeq/core/design/app_colors.dart';
import 'package:teeq/core/design/app_layout.dart';
import 'package:teeq/core/design/app_radius.dart';
import 'package:teeq/core/design/app_spacing.dart';
import 'package:teeq/core/design/app_text_styles.dart';
import 'package:teeq/features/call/presentation/call_question_texts.dart';

/// 통화 전 안내 창에서 조용한 곳을 권하는 도움말 상자. 마이크 아이콘과 문구를 가운데에 놓는다.
class CallQuietPlaceTipBox extends StatelessWidget {
  const CallQuietPlaceTipBox({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: AppLayout.callTipBoxHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space8),
      decoration: BoxDecoration(
        color: AppColors.accentSurface,
        borderRadius: AppRadius.borderRadiusMd,
        border: Border.all(
          color: AppColors.accentSoft,
          width: AppBorderWidths.thin,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: AppSpacing.space4,
        children: [
          SizedBox.square(
            dimension: AppLayout.callTipIconSize,
            child: Center(child: SvgPicture.asset(AppAssets.microphoneIcon)),
          ),
          const Flexible(
            child: Text(
              CallQuestionTexts.introQuietPlaceTip,
              style: AppTextStyles.caption12MediumMultiline,
            ),
          ),
        ],
      ),
    );
  }
}
