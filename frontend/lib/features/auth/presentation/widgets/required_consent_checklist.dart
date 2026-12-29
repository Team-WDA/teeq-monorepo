import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teeq/core/design/app_colors.dart';
import 'package:teeq/core/design/app_layout.dart';
import 'package:teeq/core/design/app_spacing.dart';
import 'package:teeq/core/design/app_text_styles.dart';
import 'package:teeq/core/router/app_routes.dart';
import 'package:teeq/core/ui/checkbox/rounded_square_checkbox.dart';
import 'package:teeq/features/auth/domain/consent_type.dart';
import 'package:teeq/features/my_page/domain/legal_document.dart';

/// 필수 동의 목록. [requiredConsentTypes]만 보여 주고, 전체 동의는 그 항목들에서 파생되는 값이다.
/// 문서가 있는 항목은 문구를 누르면 상세 화면을 연다.
class RequiredConsentChecklist extends StatefulWidget {
  const RequiredConsentChecklist({
    super.key,
    required this.requiredConsentTypes,
    required this.agreedConsentTypes,
    required this.onChanged,
  });

  final Set<ConsentType> requiredConsentTypes;
  final Set<ConsentType> agreedConsentTypes;

  /// 체크가 바뀐 뒤의 동의 항목 전체를 넘긴다.
  final ValueChanged<Set<ConsentType>> onChanged;

  @override
  State<RequiredConsentChecklist> createState() =>
      _RequiredConsentChecklistState();
}

class _RequiredConsentChecklistState extends State<RequiredConsentChecklist> {
  bool _isDetailRouteOpen = false;

  Future<void> _openDetail(LegalDocumentType document) async {
    // 상세가 열려 있는 동안 연속 탭으로 중복 이동하지 않는다.
    if (_isDetailRouteOpen) {
      return;
    }
    _isDetailRouteOpen = true;
    try {
      await context.push(switch (document) {
        LegalDocumentType.serviceTerms => AppRoutes.serviceTerms,
        LegalDocumentType.privacyPolicy => AppRoutes.privacyPolicy,
        LegalDocumentType.externalAiTransfer => AppRoutes.externalAiTransfer,
      });
    } finally {
      _isDetailRouteOpen = false;
    }
  }

  void _changeAll(bool isAgreed) {
    widget.onChanged(isAgreed ? {...widget.requiredConsentTypes} : const {});
  }

  void _change(ConsentType type, bool isAgreed) {
    widget.onChanged(
      isAgreed
          ? {...widget.agreedConsentTypes, type}
          : widget.agreedConsentTypes.difference({type}),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ConsentRow(
          label: '전체 동의',
          labelStyle: AppTextStyles.body16Medium,
          isChecked: widget.agreedConsentTypes.containsAll(
            widget.requiredConsentTypes,
          ),
          onChanged: _changeAll,
        ),
        const SizedBox(height: AppSpacing.space8),
        for (final type in ConsentType.values)
          if (widget.requiredConsentTypes.contains(type)) ...[
            _buildConsentRow(type),
            const SizedBox(height: AppSpacing.space8),
          ],
        Text(
          '필수 항목에 모두 동의하면 다음으로 진행할 수 있어.',
          style: AppTextStyles.caption12SemiBoldMultiline.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildConsentRow(ConsentType type) {
    final document = type.document;
    return _ConsentRow(
      label: type.label,
      // 밑줄은 눌러서 상세를 볼 수 있는 문구에만 넣는다.
      labelStyle: document == null
          ? AppTextStyles.body14Medium
          : AppTextStyles.body14Medium.copyWith(
              decoration: TextDecoration.underline,
            ),
      isChecked: widget.agreedConsentTypes.contains(type),
      onChanged: (isAgreed) => _change(type, isAgreed),
      onLabelTap: document == null ? null : () => _openDetail(document),
    );
  }
}

/// 동의 한 줄. [onLabelTap]이 없으면 줄 전체가 토글 영역이고,
/// 있으면 체크박스만 토글하고 문구 영역은 상세 보기 탭 영역이다.
class _ConsentRow extends StatelessWidget {
  const _ConsentRow({
    required this.label,
    required this.labelStyle,
    required this.isChecked,
    required this.onChanged,
    this.onLabelTap,
  });

  final String label;
  final TextStyle labelStyle;
  final bool isChecked;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onLabelTap;

  @override
  Widget build(BuildContext context) {
    final onLabelTap = this.onLabelTap;
    if (onLabelTap == null) {
      return _buildWholeRowToggle();
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppLayout.consentRowHeight),
      child: Row(
        children: [
          Semantics(
            button: true,
            checked: isChecked,
            label: label,
            onTap: () => onChanged(!isChecked),
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(!isChecked),
              // 체크박스와 오른쪽 여백까지 행 높이 전체를 토글 영역으로 쓴다.
              child: SizedBox(
                height: AppLayout.consentRowHeight,
                child: Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.space10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: IgnorePointer(
                      child: RoundedSquareCheckbox(
                        isChecked: isChecked,
                        onChanged: (_) {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              button: true,
              label: '$label 상세 보기',
              onTap: onLabelTap,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onLabelTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppLayout.consentRowHeight,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(label, style: labelStyle),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWholeRowToggle() {
    return Semantics(
      button: true,
      checked: isChecked,
      label: label,
      onTap: () => onChanged(!isChecked),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!isChecked),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppLayout.consentRowHeight,
          ),
          child: Row(
            children: [
              IgnorePointer(
                child: RoundedSquareCheckbox(
                  isChecked: isChecked,
                  onChanged: (_) {},
                ),
              ),
              const SizedBox(width: AppSpacing.space10),
              Expanded(child: Text(label, style: labelStyle)),
            ],
          ),
        ),
      ),
    );
  }
}
