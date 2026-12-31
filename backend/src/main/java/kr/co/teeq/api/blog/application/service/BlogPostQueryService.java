package kr.co.teeq.api.blog.application.service;

import java.util.List;
import java.util.UUID;
import kr.co.teeq.api.blog.application.dto.response.BlogPostAdminPageResponse;
import kr.co.teeq.api.blog.application.dto.response.BlogPostAdminResponse;
import kr.co.teeq.api.blog.application.dto.response.BlogPostDetailResponse;
import kr.co.teeq.api.blog.application.dto.response.BlogPostListResponse;
import kr.co.teeq.api.blog.application.dto.response.BlogPostSummaryResponse;
import kr.co.teeq.api.blog.core.constant.BlogPostStatus;
import kr.co.teeq.api.blog.core.entity.BlogPost;
import kr.co.teeq.api.blog.core.repository.BlogPostRepository;
import kr.co.teeq.api.common.core.exception.CustomException;
import kr.co.teeq.api.common.core.exception.ErrorCode;
import kr.co.teeq.api.media.application.service.MediaService;
import kr.co.teeq.api.media.core.constant.MediaCategory;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 블로그 글 조회. 소개 사이트에는 발행한 글만, 관리자 화면에는 모든 상태의 글을 돌려준다.
 */
@Service
@RequiredArgsConstructor
public class BlogPostQueryService {

    // 요청의 정렬은 무시하고 항상 최근에 만든 글이 먼저 오게 한다
    private static final Sort ADMIN_SORT = Sort.by(Sort.Order.desc("createdAt"), Sort.Order.desc("id"));

    private final BlogPostRepository blogPostRepository;
    private final MediaService mediaService;

    @Transactional(readOnly = true)
    public BlogPostListResponse getPublished() {
        List<BlogPostSummaryResponse> items = blogPostRepository
            .findAllByStatusAndDeletedFalseOrderByPublishedDateDescCreatedAtDesc(BlogPostStatus.PUBLISHED).stream()
            .map(blogPost -> new BlogPostSummaryResponse(blogPost.getSlug(), blogPost.getTitle(),
                blogPost.getSummary(), blogPost.getCategory(), coverImageUrl(blogPost),
                blogPost.getCoverBackgroundColor(), blogPost.getAuthorName(), blogPost.getPublishedDate()))
            .toList();
        return new BlogPostListResponse(items);
    }

    @Transactional(readOnly = true)
    public BlogPostDetailResponse getPublishedBySlug(String slug) {
        BlogPost blogPost = blogPostRepository.findBySlugAndStatusAndDeletedFalse(slug, BlogPostStatus.PUBLISHED)
            .orElseThrow(() -> new CustomException(ErrorCode.BLOG_POST_NOT_FOUND));
        return new BlogPostDetailResponse(blogPost.getSlug(), blogPost.getTitle(), blogPost.getSummary(),
            blogPost.getCategory(), coverImageUrl(blogPost), blogPost.getCoverBackgroundColor(),
            blogPost.getAuthorName(), blogPost.getPublishedDate(), blogPost.getBody());
    }

    // status가 null이면 전체를 조회한다
    @Transactional(readOnly = true)
    public BlogPostAdminPageResponse searchForAdmin(BlogPostStatus status, Pageable pageable) {
        Pageable fixedSortPageable = PageRequest.of(pageable.getPageNumber(), pageable.getPageSize(), ADMIN_SORT);
        Page<BlogPost> page = status == null
            ? blogPostRepository.findAllByDeletedFalse(fixedSortPageable)
            : blogPostRepository.findAllByStatusAndDeletedFalse(status, fixedSortPageable);
        return new BlogPostAdminPageResponse(page.getContent().stream().map(this::toAdminResponse).toList(),
            page.getNumber(), page.getSize(), page.getTotalElements());
    }

    @Transactional(readOnly = true)
    public BlogPostAdminResponse getForAdmin(UUID blogPostId) {
        return blogPostRepository.findByIdAndDeletedFalse(blogPostId)
            .map(this::toAdminResponse)
            .orElseThrow(() -> new CustomException(ErrorCode.BLOG_POST_NOT_FOUND));
    }

    private BlogPostAdminResponse toAdminResponse(BlogPost blogPost) {
        return new BlogPostAdminResponse(blogPost.getId(), blogPost.getStatus(), blogPost.getSlug(),
            blogPost.getTitle(), blogPost.getSummary(), blogPost.getCategory(), blogPost.getCoverImageKey(),
            coverImageUrl(blogPost), blogPost.getCoverBackgroundColor(), blogPost.getAuthorName(),
            blogPost.getPublishedDate(), blogPost.getBody(), blogPost.getUpdatedAt());
    }

    private String coverImageUrl(BlogPost blogPost) {
        return blogPost.getCoverImageKey() == null
            ? null
            : mediaService.urlFor(MediaCategory.BLOG_IMAGE, blogPost.getCoverImageKey());
    }

}
