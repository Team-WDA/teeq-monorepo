package kr.co.teeq.api.call.core.constant;

/**
 * 회원별 하루 통화 한도 규칙. 요청 검증과 API 문서가 같은 값을 참조한다.
 */
public final class CallLimitPolicy {

    public static final int MIN_DAILY_LIMIT_SECONDS = 1;

    private CallLimitPolicy() {
    }

}
