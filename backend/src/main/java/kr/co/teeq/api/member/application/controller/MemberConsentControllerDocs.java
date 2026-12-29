package kr.co.teeq.api.member.application.controller;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import kr.co.teeq.api.common.application.exception.ErrorResponse;
import kr.co.teeq.api.member.application.dto.request.MemberConsentRecordRequest;
import kr.co.teeq.api.member.application.dto.response.MemberConsentStatusResponse;
import kr.co.teeq.api.member.core.principal.AuthenticatedMember;
import org.springframework.http.ResponseEntity;

@Tag(name = "회원 동의", description = "필수 동의 기록 조회와 저장")
public interface MemberConsentControllerDocs {

    @Operation(summary = "내 동의 상태 조회",
        description = """
            필수 동의 4개(`SERVICE_TERMS`, `PRIVACY_POLICY`, `AGE_OVER_FOURTEEN`, `EXTERNAL_AI_TRANSFER`) 중 기록이 없는 항목을 반환한다.
            앱은 실행할 때 호출해 `consentRequired`가 true면 동의 화면을 보여 준다.
            문서 버전이 바뀐 것만으로는 true가 되지 않는다.""")
    @ApiResponses({
        @ApiResponse(responseCode = "200", description = "조회 성공"),
        @ApiResponse(responseCode = "401",
            description = "`UNAUTHENTICATED`: Authorization 헤더가 없거나 Access Token이 유효하지 않거나 삭제된 회원임. `EXPIRED_TOKEN`: Access Token이 만료됨(토큰 재발급 후 재시도)",
            content = @Content(schema = @Schema(implementation = ErrorResponse.class)))
    })
    ResponseEntity<MemberConsentStatusResponse> getConsentStatus(
        @Parameter(hidden = true) AuthenticatedMember authenticatedMember);

    @Operation(summary = "동의 기록 저장",
        description = """
            동의한 항목과 문서 버전을 기록하고, 저장한 뒤의 동의 상태를 반환한다. 동의 시각은 서버가 정한다.
            항목과 버전이 같은 기록이 이미 있으면 새로 저장하지 않고 성공으로 응답한다(멱등). 새 버전은 이전 기록을 남기고 추가한다.
            일부 항목만 보내도 되며, 남은 항목은 응답의 `missingConsentTypes`로 확인한다.""")
    @ApiResponses({
        @ApiResponse(responseCode = "200", description = "저장 성공(이미 기록된 경우 포함)"),
        @ApiResponse(responseCode = "400",
            description = "`INVALID_REQUEST`: 목록이 비었거나 4개를 넘거나, 항목이 비었거나, 문서가 있는 항목에 버전이 없거나 50자를 넘거나, `AGE_OVER_FOURTEEN`에 버전을 보냄(`errorMessage`에 사유). `MALFORMED_REQUEST_BODY`: 요청 본문이 올바른 JSON이 아니거나 정의되지 않은 동의 항목",
            content = @Content(schema = @Schema(implementation = ErrorResponse.class))),
        @ApiResponse(responseCode = "401",
            description = "`UNAUTHENTICATED`: Authorization 헤더가 없거나 Access Token이 유효하지 않음. `EXPIRED_TOKEN`: Access Token이 만료됨",
            content = @Content(schema = @Schema(implementation = ErrorResponse.class))),
        @ApiResponse(responseCode = "404",
            description = "`MEMBER_NOT_FOUND`: 인증 직후 회원이 삭제된 경우(드묾)",
            content = @Content(schema = @Schema(implementation = ErrorResponse.class)))
    })
    ResponseEntity<MemberConsentStatusResponse> recordConsents(
        @Parameter(hidden = true) AuthenticatedMember authenticatedMember,
        @Valid MemberConsentRecordRequest request);

}
