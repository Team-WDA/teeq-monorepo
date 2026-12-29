package kr.co.teeq.api.member.application.dto.request;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import java.util.List;

public record MemberConsentRecordRequest(
    @NotEmpty(message = "동의 항목을 하나 이상 입력해 주세요.")
    @Schema(description = "동의한 항목 목록. 1개 이상")
    List<@NotNull(message = "동의 항목을 입력해 주세요.") @Valid MemberConsentItemRequest> consents
) {

}
