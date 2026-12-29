package kr.co.teeq.api.member.application.dto.request;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

public record MemberConsentRecordRequest(
    @NotEmpty(message = "동의 항목을 하나 이상 입력해 주세요.")
    @Size(max = MAX_CONSENT_COUNT, message = "동의 항목은 4개 이하로 입력해 주세요.")
    @Schema(description = "동의한 항목 목록. 1개 이상 4개 이하")
    List<@NotNull(message = "동의 항목을 입력해 주세요.") @Valid MemberConsentItemRequest> consents
) {

    // ConsentType의 항목 수. 애노테이션에는 상수만 쓸 수 있어 숫자로 둔다
    static final int MAX_CONSENT_COUNT = 4;

}
