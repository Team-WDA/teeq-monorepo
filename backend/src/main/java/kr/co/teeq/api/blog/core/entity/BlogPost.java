package kr.co.teeq.api.blog.core.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.Objects;
import java.util.regex.Pattern;
import kr.co.teeq.api.blog.core.constant.BlogPostCategory;
import kr.co.teeq.api.blog.core.constant.BlogPostStatus;
import kr.co.teeq.api.blog.core.model.BlogPostContent;
import kr.co.teeq.api.common.core.entity.BaseEntity;
import kr.co.teeq.api.common.core.exception.CustomException;
import kr.co.teeq.api.common.core.exception.ErrorCode;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * 소개 사이트의 블로그 글. 본문은 관리자 에디터가 만든 HTML 그대로 저장한다.
 */
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
@Entity
@Table(name = "blog_post")
public class BlogPost extends BaseEntity {

    private static final String DEFAULT_COVER_BACKGROUND_COLOR = "#e7ffa3";
    private static final String DEFAULT_AUTHOR_NAME = "TeeQ 팀";
    private static final Pattern HTML_TAG = Pattern.compile("<[^>]*>");
    private static final Pattern MEDIA_TAG = Pattern.compile("<(img|video|iframe)\\b");

    // 발행한 뒤에는 공유된 링크가 깨지지 않도록 바꿀 수 없다
    @Column(length = 100)
    private String slug;

    @Column(nullable = false, length = 200)
    private String title;

    @Column(nullable = false, length = 500)
    private String summary;

    @Enumerated(EnumType.STRING)
    @Column(length = 30)
    private BlogPostCategory category;

    @Column(length = 100)
    private String coverImageKey;

    @Column(nullable = false, length = 7)
    private String coverBackgroundColor;

    @Column(nullable = false, length = 50)
    private String authorName;

    private LocalDate publishedDate;

    @Column(nullable = false, columnDefinition = "text")
    private String body;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private BlogPostStatus status;

    public static BlogPost createDraft() {
        BlogPost blogPost = new BlogPost();
        blogPost.title = "";
        blogPost.summary = "";
        blogPost.coverBackgroundColor = DEFAULT_COVER_BACKGROUND_COLOR;
        blogPost.authorName = DEFAULT_AUTHOR_NAME;
        blogPost.body = "";
        blogPost.status = BlogPostStatus.DRAFT;
        return blogPost;
    }

    public void update(BlogPostContent content) {
        if (status != BlogPostStatus.DRAFT && !Objects.equals(slug, content.slug())) {
            throw new CustomException(ErrorCode.BLOG_POST_SLUG_LOCKED);
        }
        this.slug = content.slug();
        this.title = content.title();
        this.summary = content.summary();
        this.category = content.category();
        this.coverImageKey = content.coverImageKey();
        this.coverBackgroundColor = content.coverBackgroundColor();
        this.authorName = content.authorName();
        this.publishedDate = content.publishedDate();
        this.body = content.body();
        // 공개 중인 글이 빈 항목을 가진 채 사이트에 나가지 않게 한다
        if (status == BlogPostStatus.PUBLISHED) {
            requireComplete();
        }
    }

    /**
     * 공개 상태를 바꾼다. 발행할 때 발행일이 비어 있으면 {@code today}로 채운다.
     */
    public void changeStatus(BlogPostStatus target, LocalDate today) {
        if (!status.canTransitionTo(target)) {
            throw new CustomException(ErrorCode.STATE_CONFLICT);
        }
        if (target == BlogPostStatus.PUBLISHED) {
            if (publishedDate == null) {
                this.publishedDate = today;
            }
            requireComplete();
        }
        this.status = target;
    }

    private void requireComplete() {
        boolean complete = slug != null && !title.isBlank() && !summary.isBlank() && category != null
            && coverImageKey != null && !authorName.isBlank() && publishedDate != null && hasBodyContent();
        if (!complete) {
            throw new CustomException(ErrorCode.BLOG_POST_INCOMPLETE);
        }
    }

    // 에디터는 빈 본문을 <p></p>로 만든다
    private boolean hasBodyContent() {
        return MEDIA_TAG.matcher(body).find() || !HTML_TAG.matcher(body).replaceAll("").isBlank();
    }

}
