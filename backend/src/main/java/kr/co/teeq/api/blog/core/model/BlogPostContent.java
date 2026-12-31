package kr.co.teeq.api.blog.core.model;

import java.time.LocalDate;
import kr.co.teeq.api.blog.core.constant.BlogPostCategory;

/**
 * 관리자가 편집하는 글 내용. 임시저장에서는 slug, category, coverImageKey, publishedDate가 null일 수 있다.
 */
public record BlogPostContent(
    String slug,
    String title,
    String summary,
    BlogPostCategory category,
    String coverImageKey,
    String coverBackgroundColor,
    String authorName,
    LocalDate publishedDate,
    String body
) {

}
