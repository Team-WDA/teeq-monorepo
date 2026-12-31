package kr.co.teeq.api.blog.application.service;

import java.time.Clock;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.UUID;
import kr.co.teeq.api.blog.core.constant.BlogPostStatus;
import kr.co.teeq.api.blog.core.entity.BlogPost;
import kr.co.teeq.api.blog.core.model.BlogPostContent;
import kr.co.teeq.api.blog.core.repository.BlogPostRepository;
import kr.co.teeq.api.common.core.exception.CustomException;
import kr.co.teeq.api.common.core.exception.ErrorCode;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 관리자의 블로그 글 작성·수정·상태 변경·삭제.
 */
@Service
@RequiredArgsConstructor
public class BlogPostCommandService {

    // 마이그레이션의 partial unique index 이름과 같아야 한다
    private static final String SLUG_INDEX_NAME = "uq_blog_post_slug_active";

    private final BlogPostRepository blogPostRepository;
    private final Clock clock;
    private final ZoneId koreaZoneId;

    @Transactional
    public UUID createDraft() {
        return blogPostRepository.save(BlogPost.createDraft()).getId();
    }

    @Transactional
    public void update(UUID blogPostId, BlogPostContent content) {
        BlogPost blogPost = findBlogPost(blogPostId);
        blogPost.update(content);
        try {
            blogPostRepository.saveAndFlush(blogPost);
        } catch (DataIntegrityViolationException exception) {
            String message = String.valueOf(exception.getMostSpecificCause().getMessage());
            if (message.contains(SLUG_INDEX_NAME)) {
                throw new CustomException(ErrorCode.DUPLICATE_BLOG_POST_SLUG, exception);
            }
            throw exception;
        }
    }

    @Transactional
    public void changeStatus(UUID blogPostId, BlogPostStatus target) {
        findBlogPost(blogPostId).changeStatus(target, LocalDate.now(clock.withZone(koreaZoneId)));
    }

    // 올린 이미지와 동영상 파일은 다른 글이 같은 주소를 쓸 수 있어 지우지 않는다
    @Transactional
    public void delete(UUID blogPostId) {
        findBlogPost(blogPostId).delete(clock);
    }

    private BlogPost findBlogPost(UUID blogPostId) {
        return blogPostRepository.findByIdAndDeletedFalse(blogPostId)
            .orElseThrow(() -> new CustomException(ErrorCode.BLOG_POST_NOT_FOUND));
    }

}
