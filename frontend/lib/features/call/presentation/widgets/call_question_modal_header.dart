import 'package:material_ui/material_ui.dart';
import 'package:teeq/core/design/app_colors.dart';
import 'package:teeq/core/design/app_layout.dart';
import 'package:teeq/core/design/app_text_styles.dart';
import 'package:teeq/core/ui/button/app_back_button.dart';

/// 통화 전 질문 창의 상단 줄. 왼쪽에 이전으로 가는 화살표, 가운데에 진행 문구를 둔다.
class CallQuestionModalHeader extends StatelessWidget {
  const CallQuestionModalHeader({
    super.key,
    required this.progressLabel,
    required this.onBackPressed,
  });

  final String progressLabel;
  final VoidCallback onBackPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppBackButton(onPressed: onBackPressed),
        Text(
          progressLabel,
          style: AppTextStyles.body14MediumMultiline.copyWith(
            color: AppColors.textMuted,
          ),
        ),
        // 진행 문구가 가운데에 오도록 화살표와 같은 너비를 비운다.
        const SizedBox(width: AppLayout.minimumTapTarget),
      ],
    );
  }
}
