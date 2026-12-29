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
import 'package:teeq/features/call/presentation/widgets/call_question_modal_header.dart';
import 'package:teeq/features/call/presentation/widgets/call_question_option_button.dart';

/// 통화 전 질문 창. [questionnaire]의 현재 단계 질문 하나와 선택지를 보이고, 고른 선택지를 표시한다.
/// 질문 1·2는 "1/2"·"2/2" 번호를 보이고 질문 3은 번호 대신 문구를 보인다. 질문이 모두 끝난 단계에서는 아무것도 그리지 않는다.
class CallQuestionModal extends StatelessWidget {
  const CallQuestionModal({
    super.key,
    required this.questionnaire,
    required this.onReasonSelected,
    required this.onModeSelected,
    required this.onContinuitySelected,
    required this.onBackPressed,
  });

  final CallQuestionnaire questionnaire;
  final ValueChanged<CallReason> onReasonSelected;
  final ValueChanged<CallMode> onModeSelected;
  final ValueChanged<CallContinuity> onContinuitySelected;
  final VoidCallback onBackPressed;

  @override
  Widget build(BuildContext context) {
    final String question;
    final List<Widget> options;
    switch (questionnaire.step) {
      case CallQuestionStep.reason:
        question = CallQuestionTexts.reasonQuestion;
        options = _optionButtons(
          CallQuestionTexts.reasonLabels,
          questionnaire.reason,
          onReasonSelected,
        );
      case CallQuestionStep.mode:
        question = CallQuestionTexts.modeQuestion;
        options = _optionButtons(
          CallQuestionTexts.modeLabels,
          questionnaire.mode,
          onModeSelected,
        );
      case CallQuestionStep.continuity:
        question = CallQuestionTexts.continuityQuestion;
        options = _optionButtons(
          CallQuestionTexts.continuityLabels,
          questionnaire.continuity,
          onContinuitySelected,
        );
      case CallQuestionStep.completed:
        return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      // 상단 줄은 화살표의 탭 영역(48) 때문에 시안(24)보다 사방으로 12씩 넓어 그만큼 여백을 줄인다.
      padding: const EdgeInsets.only(
        top: AppSpacing.space12,
        bottom: AppSpacing.space24,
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space8),
            child: CallQuestionModalHeader(
              progressLabel: _progressLabel(),
              onBackPressed: onBackPressed,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.space24,
              children: [
                Text(question, style: AppTextStyles.heading20Bold),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.space8,
                  children: options,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 질문 1·2는 번호, 질문 3은 번호 대신 안내 문구를 보인다.
  String _progressLabel() {
    final progressNumber = questionnaire.progressNumber;
    return progressNumber == null
        ? CallQuestionTexts.continuityProgressLabel
        : CallQuestionTexts.progress(progressNumber);
  }

  List<Widget> _optionButtons<T>(
    Map<T, String> labels,
    T? selectedValue,
    ValueChanged<T> onSelected,
  ) => [
    for (final entry in labels.entries)
      CallQuestionOptionButton(
        // 다음 질문의 같은 자리 버튼이 이 버튼의 선택 색을 이어받지 않게 한다.
        key: ValueKey(entry.key),
        label: entry.value,
        isSelected: entry.key == selectedValue,
        onPressed: () => onSelected(entry.key),
      ),
  ];
}
