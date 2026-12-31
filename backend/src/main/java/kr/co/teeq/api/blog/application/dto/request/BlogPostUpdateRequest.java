package kr.co.teeq.api.blog.application.dto.request;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;
import kr.co.teeq.api.blog.core.constant.BlogPostCategory;
import kr.co.teeq.api.blog.core.model.BlogPostContent;

/**
 * 글 저장 요청. 임시저장은 빈 항목이 있어도 되고, 발행 조건은 {@code BlogPost}가 확인한다.
 */
public record BlogPostUpdateRequest(
    @Size(max = 100, message = "글 주소는 100자 이하여야 합니다.")
    @Pattern(regexp = "^([a-z0-9]+(-[a-z0-9]+)*)?$", message = "글 주소는 영문 소문자, 숫자, 하이픈(-)만 쓸 수 있습니다.")
    String slug,
    @NotNull(message = "제목이 없습니다.")
    @Size(max = 200, message = "제목은 200자 이하여야 합니다.")
    String title,
    @NotNull(message = "요약이 없습니다.")
    @Size(max = 500, message = "요약은 500자 이하여야 합니다.")
    String summary,
    BlogPostCategory category,
    @Pattern(regexp = "^[0-9a-f-]{36}\\.(jpg|png|webp)$", message = "표지 이미지가 올바르지 않습니다.")
    String coverImageKey,
    @NotNull(message = "표지 배경색이 없습니다.")
    @Pattern(regexp = "^#[0-9a-fA-F]{6}$", message = "표지 배경색은 #RRGGBB 형식이어야 합니다.")
    String coverBackgroundColor,
    @NotNull(message = "작성자가 없습니다.")
    @Size(max = 50, message = "작성자는 50자 이하여야 합니다.")
    String authorName,
    LocalDate publishedDate,
    @NotNull(message = "본문이 없습니다.")
    String body
) {

    public BlogPostContent toContent() {
        String normalizedSlug = slug == null || slug.isEmpty() ? null : slug;
        return new BlogPostContent(normalizedSlug, title.strip(), summary.strip(), category, coverImageKey,
            coverBackgroundColor, authorName.strip(), publishedDate, body);
    }

}
