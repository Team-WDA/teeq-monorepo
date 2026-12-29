package kr.co.teeq.api.member.application.dto.request;

import com.fasterxml.jackson.annotation.JsonIgnore;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import kr.co.teeq.api.member.core.constant.ConsentType;

public record MemberConsentItemRequest(
    @NotNull(message = "동의 항목을 입력해 주세요.")
    @Schema(description = "동의 항목", example = "SERVICE_TERMS")
    ConsentType consentType,

    @Size(max = 50, message = "문서 버전은 50자 이하로 입력해 주세요.")
    @Schema(description = "동의한 문서의 버전. `AGE_OVER_FOURTEEN`은 문서가 없으므로 보내지 않고, 나머지 항목은 필수다",
        example = "2.0", nullable = true)
    String documentVersion
) {

    // 항목이 비어 있는 경우는 consentType 검증이 처리한다
    @JsonIgnore
    @AssertTrue(message = "문서가 있는 동의 항목은 문서 버전이 필요하고, 문서가 없는 항목에는 보낼 수 없습니다.")
    public boolean isDocumentVersionValid() {
        if (consentType == null) {
            return true;
        }
        return consentType.isDocumentRequired()
            ? documentVersion != null && !documentVersion.isBlank()
            : documentVersion == null;
    }

}
