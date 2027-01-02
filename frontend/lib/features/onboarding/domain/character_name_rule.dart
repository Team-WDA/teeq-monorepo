/// 캐릭터 이름 규칙(BE와 같다): 한글만, 2~10자.
final RegExp characterNamePattern = RegExp(r'^[가-힣]{2,10}$');

/// 입력 단계에서 허용하는 한 글자. IME 조합 중인 호환 자모도 막히지 않게 자모를 포함한다.
/// 천지인 키보드가 모음 조합에 쓰는 점(ㆍ, ᆞ, ᆢ, ·, •, ‥)도 포함한다. 키보드마다 보내는 문자가 다르다.
/// 점이나 자모가 남은 이름은 [characterNamePattern]이 걸러 제출되지 않는다.
final RegExp characterNameInputCharacterPattern = RegExp(
  r'[가-힣ㄱ-ㅣ\u318D\u119E\u11A2\u00B7\u2022\u2025]',
);

const int characterNameMaximumLength = 10;
