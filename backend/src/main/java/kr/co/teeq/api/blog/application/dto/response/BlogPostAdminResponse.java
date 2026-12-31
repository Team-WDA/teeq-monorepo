package kr.co.teeq.api.blog.application.dto.response;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
import kr.co.teeq.api.blog.core.constant.BlogPostCategory;
import kr.co.teeq.api.blog.core.constant.BlogPostStatus;

/**
 * 관리자 화면용 글. 임시저장 글은 slug, category, coverImageKey, coverImageUrl, publishedDate가 null일 수 있다.
 */
public record BlogPostAdminResponse(
    UUID id,
    BlogPostStatus status,
    String slug,
    String title,
    String summary,
    BlogPostCategory category,
    String coverImageKey,
    String coverImageUrl,
    String coverBackgroundColor,
    String authorName,
    LocalDate publishedDate,
    String body,
    Instant updatedAt
) {

}
