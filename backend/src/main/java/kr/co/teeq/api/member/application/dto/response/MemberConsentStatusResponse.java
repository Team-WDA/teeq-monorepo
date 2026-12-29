package kr.co.teeq.api.member.application.dto.response;

import io.swagger.v3.oas.annotations.media.Schema;
import java.util.List;
import kr.co.teeq.api.member.core.constant.ConsentType;

public record MemberConsentStatusResponse(
    @Schema(description = "동의를 받아야 하는지 여부. 기록이 없는 항목이 하나라도 있으면 true", example = "true")
    boolean consentRequired,

    @Schema(description = "동의 기록이 없는 항목. 모두 동의했으면 빈 배열",
        example = "[\"AGE_OVER_FOURTEEN\", \"EXTERNAL_AI_TRANSFER\"]")
    List<ConsentType> missingConsentTypes
) {

    public static MemberConsentStatusResponse from(List<ConsentType> missingConsentTypes) {
        return new MemberConsentStatusResponse(!missingConsentTypes.isEmpty(), missingConsentTypes);
    }

}
