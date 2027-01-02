import 'package:flutter/services.dart';
import 'package:teeq/features/onboarding/domain/character_name_rule.dart';

/// 캐릭터 이름에 쓸 수 없는 글자를 지우는 입력 포매터.
/// 조합 중에는 지우지 않는다. 천지인 키보드는 모음을 조합하는 동안 점이나 전각 콜론처럼
/// 키보드마다 다른 임시 문자를 보내는데, 이를 지우면 조합이 끊긴다.
class CharacterNameInputFormatter extends TextInputFormatter {
  final TextInputFormatter _filteringFormatter =
      FilteringTextInputFormatter.allow(characterNameInputCharacterPattern);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.isComposingRangeValid && !newValue.composing.isCollapsed) {
      return newValue;
    }
    return _filteringFormatter.formatEditUpdate(oldValue, newValue);
  }
}
