package kr.co.teeq.api.call.application.dto.response;

import io.swagger.v3.oas.annotations.media.Schema;

public record MemberTodayCallLimitResponse(
    @Schema(description = "이 회원에게 실제 적용되는 하루 기본 통화 한도(초). 회원별 한도가 있으면 그 값, 없으면 전역 기본값",
        example = "1800")
    long dailyLimitSeconds,

    @Schema(description = "회원별 한도가 설정되어 있는지 여부. false면 전역 기본값을 따름", example = "true")
    boolean dailyLimitCustomized,

    @Schema(description = "전역 기본 하루 통화 한도(초). 회원별 한도가 없는 회원에게 적용", example = "180")
    long defaultDailyLimitSeconds,

    @Schema(description = "오늘(KST) 유효한 추가 통화 시간 합계(초). 취소된 보너스는 제외", example = "300")
    long todayBonusSeconds,

    @Schema(description = "오늘(KST) 사용한 통화 시간(초)", example = "400")
    long usedSeconds,

    @Schema(description = "오늘 남은 통화 시간(초). 한도를 넘겼으면 0", example = "1700")
    long remainingSeconds
) {

}
