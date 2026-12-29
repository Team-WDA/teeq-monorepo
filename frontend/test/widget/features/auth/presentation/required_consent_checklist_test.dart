import 'dart:ui' show CheckedState;

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teeq/core/design/app_theme.dart';
import 'package:teeq/core/router/app_routes.dart';
import 'package:teeq/core/ui/checkbox/rounded_square_checkbox.dart';
import 'package:teeq/features/auth/domain/consent_type.dart';
import 'package:teeq/features/auth/presentation/widgets/required_consent_checklist.dart';

const _labels = [
  '[필수] 만 14세 이상입니다',
  '[필수] 서비스 이용약관 동의',
  '[필수] 개인정보 수집·이용 동의',
  '[필수] 외부 AI 전송 동의',
];

final _allTypes = ConsentType.values.toSet();

/// 목록을 그리고, 체크가 바뀔 때마다 넘어온 동의 항목을 모아 돌려준다.
Future<List<Set<ConsentType>>> _pump(
  WidgetTester tester, {
  Set<ConsentType>? requiredTypes,
  Set<ConsentType> agreedTypes = const {},
}) async {
  final changes = <Set<ConsentType>>[];
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: RequiredConsentChecklist(
            requiredConsentTypes: requiredTypes ?? _allTypes,
            agreedConsentTypes: agreedTypes,
            onChanged: changes.add,
          ),
        ),
      ),
      for (final path in [
        AppRoutes.serviceTerms,
        AppRoutes.privacyPolicy,
        AppRoutes.externalAiTransfer,
      ])
        GoRoute(path: path, builder: (context, state) => Text('상세 $path')),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
  await tester.pumpAndSettle();
  return changes;
}

List<bool> _checkedStates(WidgetTester tester) => tester
    .widgetList<RoundedSquareCheckbox>(find.byType(RoundedSquareCheckbox))
    .map((checkbox) => checkbox.isChecked)
    .toList();

void main() {
  testWidgets('전체 동의 아래에 나이, 이용약관, 개인정보, 외부 AI 순서로 보여 준다', (tester) async {
    await _pump(tester);

    final tops = [
      for (final label in ['전체 동의', ..._labels])
        tester.getTopLeft(find.text(label)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.byType(RoundedSquareCheckbox), findsNWidgets(5));
  });

  testWidgets('전체 동의를 탭하면 네 항목을 모두 켜고, 모두 켜져 있으면 모두 끈다', (tester) async {
    final turnedOn = await _pump(tester);
    await tester.tap(find.text('전체 동의'));
    expect(turnedOn, [_allTypes]);

    final turnedOff = await _pump(tester, agreedTypes: _allTypes);
    expect(_checkedStates(tester).first, isTrue);
    await tester.tap(find.text('전체 동의'));
    expect(turnedOff, [isEmpty]);
  });

  testWidgets('하나라도 빠지면 전체 동의는 해제 상태이고 탭하면 모두 켜진다', (tester) async {
    for (final missing in ConsentType.values) {
      final changes = await _pump(
        tester,
        agreedTypes: _allTypes.difference({missing}),
      );

      expect(_checkedStates(tester).first, isFalse);
      await tester.tap(find.text('전체 동의'));
      expect(changes, [_allTypes]);
    }
  });

  testWidgets('각 체크박스는 자기 항목만 켜고 끄며 상세를 열지 않는다', (tester) async {
    for (final (index, type) in ConsentType.values.indexed) {
      final turnedOn = await _pump(tester);
      await tester.tap(find.byType(RoundedSquareCheckbox).at(index + 1));
      expect(turnedOn, [
        {type},
      ]);

      final turnedOff = await _pump(tester, agreedTypes: _allTypes);
      await tester.tap(find.byType(RoundedSquareCheckbox).at(index + 1));
      expect(turnedOff, [
        _allTypes.difference({type}),
      ]);
      await tester.pumpAndSettle();
      expect(find.textContaining('상세 /'), findsNothing);
    }
  });

  testWidgets('체크박스 오른쪽 여백과 위아래 행 영역을 탭해도 체크만 바뀐다', (tester) async {
    final changes = await _pump(tester);
    final box = tester.getRect(find.byType(RoundedSquareCheckbox).at(2));

    await tester.tapAt(Offset(box.right + 5, box.center.dy));
    await tester.tapAt(Offset(box.center.dx, box.top - 6));
    await tester.tapAt(Offset(box.center.dx, box.bottom + 6));

    expect(changes, List.filled(3, {ConsentType.serviceTerms}));
  });

  testWidgets('문서가 있는 항목의 문구를 탭하면 체크는 그대로 두고 상세를 연다', (tester) async {
    for (final (label, path) in [
      (_labels[1], AppRoutes.serviceTerms),
      (_labels[2], AppRoutes.privacyPolicy),
      (_labels[3], AppRoutes.externalAiTransfer),
    ]) {
      final changes = await _pump(tester);

      await tester.tap(find.text(label));
      await tester.pumpAndSettle();

      expect(find.text('상세 $path'), findsOneWidget);
      expect(changes, isEmpty);
    }
  });

  testWidgets('만 14세 문구는 상세가 없어 탭하면 체크된다', (tester) async {
    final changes = await _pump(tester);

    await tester.tap(find.text(_labels.first));
    await tester.pumpAndSettle();

    expect(changes, [
      {ConsentType.ageOverFourteen},
    ]);
    expect(find.textContaining('상세 /'), findsNothing);
  });

  testWidgets('상세가 있는 문구에만 밑줄을 넣는다', (tester) async {
    await _pump(tester);

    expect(
      _labels.map(
        (label) =>
            tester.widget<Text>(find.text(label)).style?.decoration ==
            TextDecoration.underline,
      ),
      [false, true, true, true],
    );
  });

  testWidgets('요청한 항목만 보여 주고 전체 동의도 그 항목만 다룬다', (tester) async {
    const required = {
      ConsentType.ageOverFourteen,
      ConsentType.externalAiTransfer,
    };
    final changes = await _pump(tester, requiredTypes: required);

    expect(find.text(_labels[0]), findsOneWidget);
    expect(find.text(_labels[1]), findsNothing);
    expect(find.text(_labels[2]), findsNothing);
    expect(find.text(_labels[3]), findsOneWidget);
    await tester.tap(find.text('전체 동의'));
    expect(changes, [required]);
  });

  testWidgets('안내 문구를 보여 준다', (tester) async {
    await _pump(tester);

    expect(find.text('필수 항목에 모두 동의하면 다음으로 진행할 수 있어.'), findsOneWidget);
  });

  testWidgets('각 행은 체크 상태를 가진 하나의 버튼으로 노출된다', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      agreedTypes: {ConsentType.ageOverFourteen, ConsentType.serviceTerms},
    );

    for (final (label, state) in [
      ('전체 동의', CheckedState.isFalse),
      (_labels[0], CheckedState.isTrue),
      (_labels[1], CheckedState.isTrue),
      (_labels[2], CheckedState.isFalse),
      (_labels[3], CheckedState.isFalse),
    ]) {
      final SemanticsNode node = tester.getSemantics(
        find.bySemanticsLabel(label),
      );
      final flags = node.getSemanticsData().flagsCollection;
      expect(flags.isButton, isTrue);
      expect(flags.isChecked, state, reason: label);
    }
    handle.dispose();
  });
}
