package kr.co.teeq.api.auth.application.dto.request;

import com.fasterxml.jackson.annotation.JsonIgnore;
import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.Valid;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.util.Arrays;
import java.util.List;
import kr.co.teeq.api.member.application.dto.request.MemberConsentItemRequest;
import kr.co.teeq.api.member.core.constant.ConsentType;
import kr.co.teeq.api.member.core.constant.MemberValidation;

public record SignUpRequest(
    @NotBlank(message = "인증 정보를 입력해 주세요.")
    @Size(max = 4096, message = "인증 정보는 4096자 이하로 입력해 주세요.")
    @Schema(description = "Firebase ID token", example = "eyJhbGciOiJSUzI1NiIs...")
    String credential,

    @NotBlank(message = "닉네임을 입력해 주세요.")
    @Pattern(regexp = MemberValidation.NICKNAME_REGEX, message = MemberValidation.NICKNAME_MESSAGE)
    @Schema(description = "닉네임. 한글만 사용해 2~10자. 대소문자 구분 없이 중복 불가", example = "티크")
    String nickname,

    @AssertTrue(message = "서비스 이용약관에 동의해 주세요.")
    @Schema(description = "서비스 이용약관 동의(필수). true여야 가입된다.", example = "true")
    boolean serviceTermsAgreed,

    @AssertTrue(message = "개인정보 수집·이용에 동의해 주세요.")
    @Schema(description = "개인정보 수집·이용 동의(필수). true여야 가입된다.", example = "true")
    boolean privacyPolicyAgreed,

    @Schema(description = "서버에 기록할 동의 목록. 보내면 4개 항목을 하나씩 모두 넣어야 한다. 이전 버전 앱처럼 보내지 않으면 기록 없이 가입된다",
        nullable = true)
    List<@NotNull(message = "동의 항목을 입력해 주세요.") @Valid MemberConsentItemRequest> consents
) {

    // 목록을 보낸 경우에만 검사한다. null 항목은 항목 검증이 처리한다
    @JsonIgnore
    @AssertTrue(message = "필수 동의 항목을 하나씩 모두 입력해 주세요.")
    public boolean isConsentsComplete() {
        if (consents == null) {
            return true;
        }
        return consents.size() == ConsentType.values().length
            && Arrays.stream(ConsentType.values()).allMatch(this::hasConsent);
    }

    private boolean hasConsent(ConsentType consentType) {
        return consents.stream().anyMatch(consent -> consent != null && consent.consentType() == consentType);
    }

}
