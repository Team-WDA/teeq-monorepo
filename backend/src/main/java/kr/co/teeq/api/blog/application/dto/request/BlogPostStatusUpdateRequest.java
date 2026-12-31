package kr.co.teeq.api.blog.application.dto.request;

import jakarta.validation.constraints.NotNull;
import kr.co.teeq.api.blog.core.constant.BlogPostStatus;

public record BlogPostStatusUpdateRequest(
    @NotNull(message = "상태가 없습니다.")
    BlogPostStatus status
) {

}
