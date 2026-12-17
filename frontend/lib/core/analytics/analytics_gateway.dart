/// 분석 이벤트 기록 계약. 테스트에서는 메모리 구현으로 바꾼다.
abstract interface class AnalyticsGateway {
  Future<void> logScreenView(String screenName);

  /// 사용자 정의 이벤트 기록. 플러그인이 문자열·숫자만 받으므로 값은 [Object]로 두되 bool은 `1`/`0`으로 넘긴다.
  Future<void> logEvent(String name, Map<String, Object> parameters);

  Future<void> setUserId(String? userId);

  /// 모든 이벤트에 붙일 기본 파라미터. 플러그인이 문자열·숫자만 받으므로 숫자만 허용해 bool을 컴파일 때 막는다.
  Future<void> setDefaultEventParameters(Map<String, num> parameters);
}
