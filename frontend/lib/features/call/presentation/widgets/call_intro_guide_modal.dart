import 'package:material_ui/material_ui.dart';
import 'package:teeq/core/design/app_colors.dart';
import 'package:teeq/core/design/app_radius.dart';
import 'package:teeq/core/design/app_spacing.dart';
import 'package:teeq/core/design/app_text_styles.dart';
import 'package:teeq/features/call/presentation/call_question_texts.dart';
import 'package:teeq/features/call/presentation/widgets/call_intro_action_button.dart';
import 'package:teeq/features/call/presentation/widgets/call_quiet_place_tip_box.dart';

/// 통화 화면 위에 띄우는 통화 전 안내 창. 질문을 거칠지 바로 통화할지 고른다.
/// 통화를 만드는 동안에는 누른 버튼을 로딩으로, 다른 버튼을 흐리게 보이고 둘 다 탭을 무시한다.
class CallIntroGuideModal extends StatelessWidget {
  const CallIntroGuideModal({
    super.key,
    required this.checkQuestionsStatus,
    required this.callNowStatus,
    required this.onCheckQuestions,
    required this.onCallNow,
  });

  final CallIntroActionButtonStatus checkQuestionsStatus;
  final CallIntroActionButtonStatus callNowStatus;
  final VoidCallback onCheckQuestions;
  final VoidCallback onCallNow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space20,
        AppSpacing.space32,
        AppSpacing.space20,
        AppSpacing.space24,
      ),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.borderRadiusLg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space16,
        children: [
          const Text(
            CallQuestionTexts.introTitle,
            style: AppTextStyles.heading20Bold,
          ),
          Text(
            CallQuestionTexts.introDescription,
            style: AppTextStyles.body14MediumMultiline.copyWith(
              color: AppColors.textPrimarySubtle,
            ),
          ),
          const CallQuietPlaceTipBox(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.space6,
            children: [
              CallIntroActionButton(
                label: CallQuestionTexts.introCheckQuestionsLabel,
                isPrimary: true,
                status: checkQuestionsStatus,
                onPressed: onCheckQuestions,
              ),
              CallIntroActionButton(
                label: CallQuestionTexts.introCallNowLabel,
                isPrimary: false,
                status: callNowStatus,
                onPressed: onCallNow,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
