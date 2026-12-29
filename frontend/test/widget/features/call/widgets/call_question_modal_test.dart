import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teeq/core/design/app_colors.dart';
import 'package:teeq/core/design/app_layout.dart';
import 'package:teeq/core/design/app_theme.dart';
import 'package:teeq/features/call/domain/call_continuity.dart';
import 'package:teeq/features/call/domain/call_mode.dart';
import 'package:teeq/features/call/domain/call_questionnaire.dart';
import 'package:teeq/features/call/domain/call_reason.dart';
import 'package:teeq/core/ui/button/app_back_button.dart';
import 'package:teeq/features/call/presentation/widgets/call_question_modal.dart';
import 'package:teeq/features/call/presentation/widgets/call_question_option_button.dart';

Widget _wrap(
  CallQuestionnaire questionnaire, {
  ValueChanged<CallReason>? onReasonSelected,
  ValueChanged<CallMode>? onModeSelected,
  ValueChanged<CallContinuity>? onContinuitySelected,
  VoidCallback? onBackPressed,
}) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(
    body: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppLayout.horizontalMargin,
      ),
      child: Center(
        child: SingleChildScrollView(
          child: CallQuestionModal(
            questionnaire: questionnaire,
            onReasonSelected: onReasonSelected ?? (_) {},
            onModeSelected: onModeSelected ?? (_) {},
            onContinuitySelected: onContinuitySelected ?? (_) {},
            onBackPressed: onBackPressed ?? () {},
          ),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('question 1 shows 1/2 and every reason option', (tester) async {
    await tester.pumpWidget(
      _wrap(const CallQuestionnaire(hasPreviousCall: false)),
    );

    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('왜 전화했어?'), findsOneWidget);
    expect(
      find.byType(CallQuestionOptionButton),
      findsNWidgets(CallReason.values.length),
    );
  });

  testWidgets('question 2 shows 2/2 and the four modes', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const CallQuestionnaire(
          hasPreviousCall: false,
          step: CallQuestionStep.mode,
        ),
      ),
    );

    expect(find.text('2/2'), findsOneWidget);
    expect(find.text('오늘 뭐 하고 싶어?'), findsOneWidget);
    expect(find.text('그냥 평소처럼 수다 떨래'), findsOneWidget);
    expect(find.byType(CallQuestionOptionButton), findsNWidgets(4));
  });

  testWidgets('question 3 shows no number', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const CallQuestionnaire(
          hasPreviousCall: true,
          step: CallQuestionStep.continuity,
        ),
      ),
    );

    expect(find.text('지난번 얘기 이어서 할까?'), findsOneWidget);
    expect(find.text('이어서 대화하기'), findsOneWidget);
    expect(find.text('새로운 내용으로 대화하기'), findsOneWidget);
    expect(find.textContaining('/2'), findsNothing);
    expect(find.text('하나만 더!'), findsOneWidget);
  });

  testWidgets('tapping an option reports it once', (tester) async {
    final selectedModes = <CallMode>[];
    await tester.pumpWidget(
      _wrap(
        const CallQuestionnaire(
          hasPreviousCall: false,
          step: CallQuestionStep.mode,
        ),
        onModeSelected: selectedModes.add,
      ),
    );

    await tester.tap(find.text('그냥 평소처럼 수다 떨래'));

    expect(selectedModes, [CallMode.chat]);
  });

  testWidgets('tapping a continuity option reports it', (tester) async {
    final selected = <CallContinuity>[];
    await tester.pumpWidget(
      _wrap(
        const CallQuestionnaire(
          hasPreviousCall: true,
          step: CallQuestionStep.continuity,
        ),
        onContinuitySelected: selected.add,
      ),
    );

    await tester.tap(find.text('이어서 대화하기'));

    expect(selected, [CallContinuity.continuePrevious]);
  });

  testWidgets('only the selected option is highlighted', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const CallQuestionnaire(
          hasPreviousCall: false,
          reason: CallReason.lonely,
        ),
      ),
    );

    final selectedLabels = tester
        .widgetList<CallQuestionOptionButton>(
          find.byType(CallQuestionOptionButton),
        )
        .where((button) => button.isSelected)
        .map((button) => button.label);
    expect(selectedLabels, ['외로워서']);
  });

  testWidgets('the back arrow in the header reports a tap', (tester) async {
    var backCount = 0;
    await tester.pumpWidget(
      _wrap(
        const CallQuestionnaire(hasPreviousCall: false),
        onBackPressed: () => backCount++,
      ),
    );

    await tester.tap(find.byType(AppBackButton));

    expect(backCount, 1);
  });

  testWidgets('question 1 matches the design height of 524', (tester) async {
    await tester.pumpWidget(
      _wrap(const CallQuestionnaire(hasPreviousCall: false)),
    );

    expect(tester.getSize(find.byType(CallQuestionModal)).height, 524);
  });

  testWidgets('the selected color does not carry over to the next question', (
    tester,
  ) async {
    final selected = const CallQuestionnaire(hasPreviousCall: false)
        .selectReason(CallReason.lonely);
    await tester.pumpWidget(_wrap(selected));
    await tester.pumpAndSettle();

    await tester.pumpWidget(_wrap(selected.advance()));

    // 전환 애니메이션 없이 첫 프레임부터 고르지 않은 색이어야 한다.
    final colors = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(CallQuestionOptionButton),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((box) => (box.decoration as BoxDecoration).color);
    expect(colors, everyElement(AppColors.background));
  });
}
