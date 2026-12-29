import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teeq/core/auth/current_member_controller.dart';
import 'package:teeq/core/design/app_colors.dart';
import 'package:teeq/core/design/app_layout.dart';
import 'package:teeq/core/error/error_handler.dart';
import 'package:teeq/core/router/app_routes.dart';
import 'package:teeq/core/ui/progress/full_screen_loading_indicator.dart';
import 'package:teeq/features/call/domain/call_destination.dart';
import 'package:teeq/features/call/domain/call_phase.dart';
import 'package:teeq/features/call/domain/call_questionnaire.dart';
import 'package:teeq/features/call/presentation/call_phase_bottom_content.dart';
import 'package:teeq/features/call/presentation/call_phase_card_overlay.dart';
import 'package:teeq/features/call/presentation/call_phase_status_label.dart';
import 'package:teeq/features/call/presentation/call_pre_call_modal_overlay.dart';
import 'package:teeq/features/call/presentation/call_questionnaire_controller.dart';
import 'package:teeq/features/call/presentation/call_session_controller.dart';
import 'package:teeq/features/call/presentation/widgets/call_back_arrow_button.dart';
import 'package:teeq/features/call/presentation/widgets/call_character_background.dart';
import 'package:teeq/features/call/presentation/widgets/call_identity_header.dart';
import 'package:teeq/features/home/domain/home_summary.dart';
import 'package:teeq/features/home/presentation/home_summary_provider.dart';

/// 통화 화면. 울리는 중부터 종료까지 모든 단계를 한 화면에서 그린다.
/// 판단은 모두 [CallSessionController]가 하고, 이 화면은 단계별 조립과 뒤로가기·이동 연결만 한다.
/// 컨트롤러는 이 화면이 구독하는 동안만 살아 있고, 화면을 떠나면 방·포그라운드 유지와 함께 정리된다.
class CallScreen extends ConsumerStatefulWidget {
  const CallScreen({super.key});

  @override
  ConsumerState<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends ConsumerState<CallScreen>
    with WidgetsBindingObserver {
  /// 종료 이동을 한 번만 하도록 막는다.
  bool _hasNavigated = false;

  /// 다른 단계에서 울리는 화면으로 돌아온 횟수. 슬라이더 키로 써서 돌아올 때마다 손잡이를 처음 자리로 되돌린다
  /// (받기 실패, 시작 거절 뒤 재시도, 한도 화면의 "다시 통화하기").
  int _ringingEntryCount = 0;

  CallSessionController get _controller =>
      ref.read(callSessionControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 앱이 백그라운드로 가고 돌아오는 것만 컨트롤러에 전달한다.
  /// 알림 창을 내리는 등 잠깐 가려지는 `inactive`는 벨소리를 멈추지 않도록 무시한다.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
        _controller.handleAppPaused();
      case AppLifecycleState.resumed:
        _controller.handleAppResumed();
      case AppLifecycleState.inactive ||
          AppLifecycleState.hidden ||
          AppLifecycleState.detached:
        return;
    }
  }

  /// 하드웨어 뒤로가기와 화면의 뒤로가기 화살표가 함께 쓰는 처리. 카드가 떠 있으면 카드의 닫기와 같다.
  void _handleBack() {
    final controller = _controller;
    switch (ref.read(callSessionControllerProvider)) {
      case CallIntroGuide() ||
          CallPreparing() ||
          CallRinging() ||
          CallRequestingPermission() ||
          CallPermissionRequired():
        controller.rejectIncomingCall();
      case CallQuestioning():
        // 질문 안에서 한 단계 물러나고, 첫 질문이면 안내 창으로 돌아간다.
        final canGoBack = ref
            .read(callQuestionnaireControllerProvider.notifier)
            .goBack();
        if (!canGoBack) {
          controller.returnToIntroGuide();
        }
      case CallStarting() || CallConnecting():
        controller.requestEnd();
      case CallInProgress(:final isEndConfirmationVisible):
        if (isEndConfirmationVisible) {
          controller.cancelEnd();
        } else {
          controller.requestEnd();
        }
      case CallConnectionNotice():
        controller.closeConnectionNotice();
      case CallLimitReached(:final callStarted):
        if (callStarted) {
          controller.finishLimitScreenToFeedback();
        } else {
          controller.finishLimitScreenToHome();
        }
      case CallFinished():
        return;
    }
  }

  void _handlePhaseChanged(CallPhase? previous, CallPhase next) {
    if (next is CallRinging && previous is! CallRinging) {
      setState(() => _ringingEntryCount += 1);
    }
    _navigateOnFinished(next);
  }

  /// 질문이 모두 끝나면 고른 값을 컨트롤러에 한 번 넘기고 질문 진행을 처음으로 되돌린다.
  void _handleQuestionnaireChanged(
    CallQuestionnaire? previous,
    CallQuestionnaire next,
  ) {
    if (previous != null) {
      _controller.questionnaireChanged(previous, next);
    }
    if (next.step != CallQuestionStep.completed ||
        previous?.step == CallQuestionStep.completed) {
      return;
    }
    _controller.completeQuestions(next.toSelection());
    ref.read(callQuestionnaireControllerProvider.notifier).reset();
  }

  void _navigateOnFinished(CallPhase next) {
    if (next is! CallFinished || _hasNavigated || !mounted) {
      return;
    }
    _hasNavigated = true;
    switch (next.destination) {
      case CallDestinationFeedback(:final callSessionId):
        context.pushReplacement(
          AppRoutes.feedbackClosingLocation(callSessionId),
        );
      case CallDestinationHome():
        context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 화면이 떠 있는 동안 컨트롤러를 붙잡아 둔다.
    final phase = ref.watch(callSessionControllerProvider);
    ref.listen(callSessionControllerProvider, _handlePhaseChanged);
    ref.listen(
      callQuestionnaireControllerProvider,
      _handleQuestionnaireChanged,
    );
    final memberId = ref.watch(
      currentMemberControllerProvider.select((member) => member?.memberId),
    );
    final HomeSummary? summary;
    if (memberId == null) {
      summary = null;
    } else {
      ref.listen(homeSummaryProvider(memberId), (previous, next) {
        if (next case AsyncError(:final error)) {
          // 홈·피드백 화면과 같이 첫 조회 실패일 때만 막는다.
          ref
              .read(errorHandlerProvider)
              .handle(error, blocking: !next.hasValue);
        }
      });
      summary = ref.watch(homeSummaryProvider(memberId)).value;
    }
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _handleBack();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.callScreenBackground,
        body: summary == null
            ? const FullScreenLoadingIndicator()
            : _CallScreenLayers(
                phase: phase,
                summary: summary,
                controller: _controller,
                answerSliderKey: ValueKey(_ringingEntryCount),
                onBackPressed: _handleBack,
              ),
      ),
    );
  }
}

/// 배경 → 상단 이름 → 하단 조작 → (받기 전이면) 어두운 층과 안내·질문 창 → 뒤로가기 → (카드 단계면) 어두운 층과 카드
/// 순서로 쌓는다. 뒤로가기는 안내 창 위에 있어야 창이 떠 있어도 누를 수 있다.
/// 질문 창은 자체 뒤로가기가 있으므로, 질문 중에는 화면의 뒤로가기를 어두운 층 아래에 두어 누를 수 없게 한다.
class _CallScreenLayers extends StatelessWidget {
  const _CallScreenLayers({
    required this.phase,
    required this.summary,
    required this.controller,
    required this.answerSliderKey,
    required this.onBackPressed,
  });

  final CallPhase phase;
  final HomeSummary summary;
  final CallSessionController controller;
  final Key answerSliderKey;
  final VoidCallback onBackPressed;

  @override
  Widget build(BuildContext context) {
    final isQuestioning = phase is CallQuestioning;
    final backArrow = SafeArea(
      child: Stack(
        children: [
          Positioned(
            top: AppLayout.callBackButtonTopOffset,
            left: AppLayout.callBackButtonLeftOffset,
            child: ExcludeSemantics(
              excluding: isQuestioning,
              child: CallBackArrowButton(onPressed: onBackPressed),
            ),
          ),
        ],
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: CallCharacterBackground(
            characterType: summary.characterType,
            characterMood: summary.characterMood,
          ),
        ),
        SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: AppLayout.callIdentityHeaderTopOffset,
                left: AppLayout.horizontalMargin,
                right: AppLayout.horizontalMargin,
                child: CallIdentityHeader(
                  characterName: summary.characterName,
                  statusLabel: callPhaseStatusLabel(phase),
                ),
              ),
              CallPhaseBottomContent(
                phase: phase,
                controller: controller,
                answerSliderKey: answerSliderKey,
              ),
            ],
          ),
        ),
        if (isQuestioning) backArrow,
        CallPreCallModalOverlay(
          phase: phase,
          controller: controller,
          onBackPressed: onBackPressed,
        ),
        if (!isQuestioning) backArrow,
        CallPhaseCardOverlay(
          phase: phase,
          characterName: summary.characterName,
          controller: controller,
        ),
      ],
    );
  }
}
