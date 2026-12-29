import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teeq/core/design/app_colors.dart';
import 'package:teeq/core/design/app_layout.dart';
import 'package:teeq/features/call/domain/call_phase.dart';
import 'package:teeq/features/call/presentation/call_questionnaire_controller.dart';
import 'package:teeq/features/call/presentation/call_session_controller.dart';
import 'package:teeq/features/call/presentation/widgets/call_intro_action_button.dart';
import 'package:teeq/features/call/presentation/widgets/call_intro_guide_modal.dart';
import 'package:teeq/features/call/presentation/widgets/call_question_modal.dart';

/// 받기 전 단계(안내 창·통화 준비 중·질문)에서 화면 전체를 어둡게 덮고 가운데에 창을 띄운다.
/// 그 밖의 단계에서는 아무것도 그리지 않는다. 질문 진행은 [callQuestionnaireControllerProvider]가 맡고,
/// 통화를 만드는 일은 [controller]가 맡는다.
class CallPreCallModalOverlay extends ConsumerWidget {
  const CallPreCallModalOverlay({
    super.key,
    required this.phase,
    required this.controller,
    required this.onBackPressed,
  });

  final CallPhase phase;
  final CallSessionController controller;

  /// 질문 창 안의 뒤로가기.
  final VoidCallback onBackPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modal = _modal(ref);
    if (modal == null) {
      return const SizedBox.shrink();
    }
    // 어두운 층은 아래 화면의 입력도 막는다(ColoredBox는 자기 영역의 터치를 받는다).
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.scrimSoft),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppLayout.horizontalMargin,
              ),
              child: modal,
            ),
          ),
        ),
      ],
    );
  }

  Widget? _modal(WidgetRef ref) {
    final questionnaireController = ref.read(
      callQuestionnaireControllerProvider.notifier,
    );
    return switch (phase) {
      CallIntroGuide() || CallPreparing() => CallIntroGuideModal(
        checkQuestionsStatus: _introButtonStatus(asksQuestions: true),
        callNowStatus: _introButtonStatus(asksQuestions: false),
        onCheckQuestions: () {
          // 안내 창에서 다시 들어올 때마다 질문을 처음부터 시작한다.
          questionnaireController.reset();
          unawaited(controller.prepareCall(CallIntroChoice.checkQuestions));
        },
        onCallNow: () =>
            unawaited(controller.prepareCall(CallIntroChoice.callNow)),
      ),
      CallQuestioning() => CallQuestionModal(
        questionnaire: ref.watch(callQuestionnaireControllerProvider),
        onReasonSelected: questionnaireController.selectReason,
        onModeSelected: questionnaireController.selectMode,
        onContinuitySelected: questionnaireController.selectContinuity,
        onBackPressed: onBackPressed,
      ),
      _ => null,
    };
  }

  /// 통화를 만드는 중이면 누른 버튼은 로딩, 다른 버튼은 흐리게 보인다.
  CallIntroActionButtonStatus _introButtonStatus({
    required bool asksQuestions,
  }) => switch (phase) {
    CallPreparing(asksQuestions: final pressed) =>
      pressed == asksQuestions
          ? CallIntroActionButtonStatus.loading
          : CallIntroActionButtonStatus.dimmed,
    _ => CallIntroActionButtonStatus.enabled,
  };
}
