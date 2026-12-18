package kr.co.teeq.api.call.application.dto.request;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import kr.co.teeq.api.call.core.constant.CallLimitPolicy;

public record CallLimitChangeRequest(
    @NotNull(message = "하루 기본 한도를 입력해 주세요.")
    @Min(value = CallLimitPolicy.MIN_DAILY_LIMIT_SECONDS, message = "하루 기본 한도는 1초 이상이어야 합니다.")
    @Schema(description = "회원별 하루 기본 통화 한도(초). 1 이상", example = "600")
    Integer seconds
) {

}
