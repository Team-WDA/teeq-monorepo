package kr.co.teeq.api.blog.application.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;

import java.sql.SQLException;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.util.Optional;
import java.util.UUID;
import kr.co.teeq.api.blog.core.constant.BlogPostCategory;
import kr.co.teeq.api.blog.core.constant.BlogPostStatus;
import kr.co.teeq.api.blog.core.entity.BlogPost;
import kr.co.teeq.api.blog.core.model.BlogPostContent;
import kr.co.teeq.api.blog.core.repository.BlogPostRepository;
import kr.co.teeq.api.common.core.exception.CustomException;
import kr.co.teeq.api.common.core.exception.ErrorCode;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.dao.DataIntegrityViolationException;

@ExtendWith(MockitoExtension.class)
class BlogPostCommandServiceTest {

    private static final UUID BLOG_POST_ID = UUID.fromString("0198a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b");
    // UTC로는 12월 30일, 한국 시간으로는 12월 31일
    private static final Instant NOW = Instant.parse("2026-12-30T16:00:00Z");
    private static final BlogPostContent CONTENT = new BlogPostContent("cold-start", "제목", "요약",
        BlogPostCategory.AI, "a.png", "#bbff00", "TeeQ 팀", null, "<p>본문</p>");

    @Mock
    private BlogPostRepository blogPostRepository;

    private BlogPostCommandService blogPostCommandService;

    @BeforeEach
    void setUp() {
        blogPostCommandService = new BlogPostCommandService(blogPostRepository, Clock.fixed(NOW, ZoneOffset.UTC),
            ZoneId.of("Asia/Seoul"));
    }

    @Test
    void changeStatus_publish_usesKoreanDate() {
        BlogPost blogPost = BlogPost.createDraft();
        blogPost.update(CONTENT);
        given(blogPostRepository.findByIdAndDeletedFalse(BLOG_POST_ID)).willReturn(Optional.of(blogPost));

        blogPostCommandService.changeStatus(BLOG_POST_ID, BlogPostStatus.PUBLISHED);

        assertThat(blogPost.getPublishedDate()).isEqualTo(LocalDate.of(2026, 12, 31));
    }

    @Test
    void update_duplicatedSlug_throwsDuplicate() {
        given(blogPostRepository.findByIdAndDeletedFalse(BLOG_POST_ID))
            .willReturn(Optional.of(BlogPost.createDraft()));
        given(blogPostRepository.saveAndFlush(any())).willThrow(new DataIntegrityViolationException("중복",
            new SQLException("duplicate key value violates unique constraint \"uq_blog_post_slug_active\"")));

        assertThatThrownBy(() -> blogPostCommandService.update(BLOG_POST_ID, CONTENT))
            .isInstanceOfSatisfying(CustomException.class, exception ->
                assertThat(exception.getErrorCode()).isEqualTo(ErrorCode.DUPLICATE_BLOG_POST_SLUG));
    }

    @Test
    void delete_marksDeleted() {
        BlogPost blogPost = BlogPost.createDraft();
        given(blogPostRepository.findByIdAndDeletedFalse(BLOG_POST_ID)).willReturn(Optional.of(blogPost));

        blogPostCommandService.delete(BLOG_POST_ID);

        assertThat(blogPost.isDeleted()).isTrue();
        assertThat(blogPost.getDeletedAt()).isEqualTo(NOW);
    }

    @Test
    void update_missing_throwsNotFound() {
        given(blogPostRepository.findByIdAndDeletedFalse(BLOG_POST_ID)).willReturn(Optional.empty());

        assertThatThrownBy(() -> blogPostCommandService.update(BLOG_POST_ID, CONTENT))
            .isInstanceOfSatisfying(CustomException.class, exception ->
                assertThat(exception.getErrorCode()).isEqualTo(ErrorCode.BLOG_POST_NOT_FOUND));
    }

}
