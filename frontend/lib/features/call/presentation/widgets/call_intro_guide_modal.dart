import 'package:material_ui/material_ui.dart';
import 'package:teeq/core/design/app_colors.dart';
import 'package:teeq/core/design/app_radius.dart';
import 'package:teeq/core/design/app_spacing.dart';
import 'package:teeq/core/design/app_text_styles.dart';
import 'package:teeq/core/ui/button/neutral_filled_button.dart';
import 'package:teeq/core/ui/button/primary_filled_button.dart';
import 'package:teeq/features/call/presentation/call_question_texts.dart';

/// 통화 화면 위에 띄우는 통화 전 안내 창. 질문을 거칠지 바로 통화할지 고른다.
/// [isPreparing]이 true이면 통화를 만드는 중이라 두 버튼을 비활성하고 로딩으로 보인다.
class CallIntroGuideModal extends StatelessWidget {
  const CallIntroGuideModal({
    super.key,
    required this.isPreparing,
    required this.onCheckQuestions,
    required this.onCallNow,
  });

  final bool isPreparing;
  final VoidCallback onCheckQuestions;
  final VoidCallback onCallNow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space20,
        vertical: AppSpacing.space24,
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
            style: AppTextStyles.title24Bold,
          ),
          Text(
            '${CallQuestionTexts.introDescriptionQuiet}\n'
            '${CallQuestionTexts.introDescriptionQuestions}',
            style: AppTextStyles.body14RegularMultiline.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          PrimaryFilledButton(
            label: CallQuestionTexts.introCheckQuestionsLabel,
            onPressed: onCheckQuestions,
            isLoading: isPreparing,
          ),
          NeutralFilledButton(
            label: CallQuestionTexts.introCallNowLabel,
            onPressed: onCallNow,
            isLoading: isPreparing,
          ),
        ],
      ),
    );
  }
}
