package kr.co.teeq.api.blog.core.entity;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.time.LocalDate;
import kr.co.teeq.api.blog.core.constant.BlogPostCategory;
import kr.co.teeq.api.blog.core.constant.BlogPostStatus;
import kr.co.teeq.api.blog.core.model.BlogPostContent;
import kr.co.teeq.api.common.core.exception.CustomException;
import kr.co.teeq.api.common.core.exception.ErrorCode;
import org.assertj.core.api.ThrowableAssert.ThrowingCallable;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

class BlogPostTest {

    private static final LocalDate TODAY = LocalDate.of(2026, 12, 31);
    private static final String COVER_KEY = "0198a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b.png";

    private static BlogPostContent content(String slug, String title, LocalDate publishedDate, String body) {
        return new BlogPostContent(slug, title, "요약", BlogPostCategory.AI, COVER_KEY, "#bbff00", "TeeQ 팀",
            publishedDate, body);
    }

    private static BlogPost published() {
        BlogPost blogPost = BlogPost.createDraft();
        blogPost.update(content("cold-start", "제목", null, "<p>본문</p>"));
        blogPost.changeStatus(BlogPostStatus.PUBLISHED, TODAY);
        return blogPost;
    }

    private static void assertErrorCode(ThrowingCallable callable, ErrorCode errorCode) {
        assertThatThrownBy(callable).isInstanceOfSatisfying(CustomException.class,
            exception -> assertThat(exception.getErrorCode()).isEqualTo(errorCode));
    }

    @Test
    void publish_fillsTodayWhenPublishedDateIsEmpty() {
        assertThat(published().getStatus()).isEqualTo(BlogPostStatus.PUBLISHED);
        assertThat(published().getPublishedDate()).isEqualTo(TODAY);
    }

    @Test
    void publish_keepsGivenPublishedDate() {
        BlogPost blogPost = BlogPost.createDraft();
        blogPost.update(content("cold-start", "제목", TODAY.minusDays(3), "<p>본문</p>"));

        blogPost.changeStatus(BlogPostStatus.PUBLISHED, TODAY);

        assertThat(blogPost.getPublishedDate()).isEqualTo(TODAY.minusDays(3));
    }

    @Test
    void publish_emptyDraft_throwsIncomplete() {
        assertErrorCode(() -> BlogPost.createDraft().changeStatus(BlogPostStatus.PUBLISHED, TODAY),
            ErrorCode.BLOG_POST_INCOMPLETE);
    }

    @ParameterizedTest
    @ValueSource(strings = {"", "<p></p>", "<p> </p><h2></h2>"})
    void publish_withoutBodyContent_throwsIncomplete(String body) {
        BlogPost blogPost = BlogPost.createDraft();
        blogPost.update(content("cold-start", "제목", null, body));

        assertErrorCode(() -> blogPost.changeStatus(BlogPostStatus.PUBLISHED, TODAY), ErrorCode.BLOG_POST_INCOMPLETE);
    }

    @Test
    void publish_withImageOnlyBody_succeeds() {
        BlogPost blogPost = BlogPost.createDraft();
        blogPost.update(content("cold-start", "제목", null, "<figure><img src=\"https://cdn/a.png\"></figure>"));

        blogPost.changeStatus(BlogPostStatus.PUBLISHED, TODAY);

        assertThat(blogPost.getStatus()).isEqualTo(BlogPostStatus.PUBLISHED);
    }

    @Test
    void update_publishedPostWithEmptyTitle_throwsIncomplete() {
        assertErrorCode(() -> published().update(content("cold-start", "", TODAY, "<p>본문</p>")),
            ErrorCode.BLOG_POST_INCOMPLETE);
    }

    @Test
    void update_slugAfterPublish_throwsLockedEvenWhenPrivate() {
        BlogPost blogPost = published();
        assertErrorCode(() -> blogPost.update(content("other", "제목", TODAY, "<p>본문</p>")),
            ErrorCode.BLOG_POST_SLUG_LOCKED);

        blogPost.changeStatus(BlogPostStatus.PRIVATE, TODAY);
        assertErrorCode(() -> blogPost.update(content("other", "제목", TODAY, "<p>본문</p>")),
            ErrorCode.BLOG_POST_SLUG_LOCKED);
    }

    @Test
    void changeStatus_rejectsNotAllowedTransitions() {
        assertErrorCode(() -> BlogPost.createDraft().changeStatus(BlogPostStatus.PRIVATE, TODAY),
            ErrorCode.STATE_CONFLICT);
        assertErrorCode(() -> published().changeStatus(BlogPostStatus.DRAFT, TODAY), ErrorCode.STATE_CONFLICT);
        assertErrorCode(() -> published().changeStatus(BlogPostStatus.PUBLISHED, TODAY), ErrorCode.STATE_CONFLICT);
    }

}
