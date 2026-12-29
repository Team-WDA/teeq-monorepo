import 'package:material_ui/material_ui.dart';
import 'package:teeq/core/design/app_colors.dart';
import 'package:teeq/core/design/app_radius.dart';
import 'package:teeq/core/design/app_spacing.dart';
import 'package:teeq/core/design/app_text_styles.dart';
import 'package:teeq/features/call/domain/call_continuity.dart';
import 'package:teeq/features/call/domain/call_mode.dart';
import 'package:teeq/features/call/domain/call_questionnaire.dart';
import 'package:teeq/features/call/domain/call_reason.dart';
import 'package:teeq/features/call/presentation/call_question_texts.dart';
import 'package:teeq/features/call/presentation/widgets/call_card_secondary_button.dart';

/// 통화 전 질문 창. [questionnaire]의 현재 단계 질문 하나와 선택지를 보이고, 선택하면 바로 알린다.
/// 질문 1·2는 "1/2"·"2/2" 번호를 보이고 질문 3은 번호가 없다. 질문이 모두 끝난 단계에서는 아무것도 그리지 않는다.
class CallQuestionModal extends StatelessWidget {
  const CallQuestionModal({
    super.key,
    required this.questionnaire,
    required this.onReasonSelected,
    required this.onModeSelected,
    required this.onContinuitySelected,
  });

  final CallQuestionnaire questionnaire;
  final ValueChanged<CallReason> onReasonSelected;
  final ValueChanged<CallMode> onModeSelected;
  final ValueChanged<CallContinuity> onContinuitySelected;

  @override
  Widget build(BuildContext context) {
    final String question;
    final List<Widget> options;
    switch (questionnaire.step) {
      case CallQuestionStep.reason:
        question = CallQuestionTexts.reasonQuestion;
        options = _optionButtons(
          CallQuestionTexts.reasonLabels,
          onReasonSelected,
        );
      case CallQuestionStep.mode:
        question = CallQuestionTexts.modeQuestion;
        options = _optionButtons(CallQuestionTexts.modeLabels, onModeSelected);
      case CallQuestionStep.continuity:
        question = CallQuestionTexts.continuityQuestion;
        options = _optionButtons(
          CallQuestionTexts.continuityLabels,
          onContinuitySelected,
        );
      case CallQuestionStep.completed:
        return const SizedBox.shrink();
    }
    final progressLabel = _progressLabel();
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
        spacing: AppSpacing.space12,
        children: [
          if (progressLabel != null)
            Text(
              progressLabel,
              style: AppTextStyles.body14SemiBold.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          Text(question, style: AppTextStyles.title24Bold),
          ...options,
        ],
      ),
    );
  }

  /// 질문 1·2는 번호, 질문 3은 번호 대신 안내 문구를 보인다.
  String? _progressLabel() {
    final progressNumber = questionnaire.progressNumber;
    if (progressNumber != null) {
      return CallQuestionTexts.progress(progressNumber);
    }
    return questionnaire.step == CallQuestionStep.continuity
        ? CallQuestionTexts.continuityProgressLabel
        : null;
  }

  List<Widget> _optionButtons<T>(
    Map<T, String> labels,
    ValueChanged<T> onSelected,
  ) => [
    for (final entry in labels.entries)
      CallCardSecondaryButton(
        label: entry.value,
        onPressed: () => onSelected(entry.key),
      ),
  ];
}
