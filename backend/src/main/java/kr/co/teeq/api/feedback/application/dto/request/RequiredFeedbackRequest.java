package kr.co.teeq.api.feedback.application.dto.request;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import kr.co.teeq.api.feedback.core.constant.AwkwardMoment;
import kr.co.teeq.api.feedback.core.constant.PreviousCallRecall;
import kr.co.teeq.api.feedback.core.constant.RevisitIntention;

public record RequiredFeedbackRequest(
    @NotNull(message = "통화 만족도를 입력해 주세요.")
    @Min(value = 1, message = "통화 만족도는 1~5 사이여야 합니다.")
    @Max(value = 5, message = "통화 만족도는 1~5 사이여야 합니다.")
    @Schema(description = "통화 만족도(1~5)", example = "4")
    Integer rating,

    @NotNull(message = "재통화 의향을 입력해 주세요.")
    @Schema(description = "재통화 의향", example = "YES")
    RevisitIntention revisitIntention,

    @Schema(description = "지난 통화 기억 여부. 두 번째 통화부터 필수이고 첫 통화에서는 보내면 안 된다.", example = "REMEMBERED",
        nullable = true)
    PreviousCallRecall previousCallRecall,

    @NotEmpty(message = "어색했던 순간을 1개 이상 선택해 주세요.")
    @Schema(description = "어색했던 순간 목록. 값은 CUT, SLOW, CONTEXT, REPEAT, QUESTIONS, PERSONA, NAME, LONG, NONE이다. "
        + "중복 불가이며 NONE은 단독으로만 선택할 수 있다.", example = "[\"CUT\", \"SLOW\"]")
    List<@NotNull(message = "어색했던 순간 선택지가 비어 있습니다.") AwkwardMoment> awkwardMoments,

    @Size(max = 100, message = "사유는 100자 이내로 입력해 주세요.")
    @Schema(description = "별점 이유(선택, 100자 이내). 별점 3점 이하에서만 보낼 수 있고 4점 이상에서 보내면 거절한다.",
        example = "질문만 해서 지루했어요", nullable = true)
    String ratingReason
) {

}
