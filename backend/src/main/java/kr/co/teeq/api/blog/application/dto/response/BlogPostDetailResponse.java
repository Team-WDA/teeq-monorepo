package kr.co.teeq.api.blog.application.dto.response;

import java.time.LocalDate;
import kr.co.teeq.api.blog.core.constant.BlogPostCategory;

public record BlogPostDetailResponse(
    String slug,
    String title,
    String summary,
    BlogPostCategory category,
    String coverImageUrl,
    String coverBackgroundColor,
    String authorName,
    LocalDate publishedDate,
    String body
) {

}
