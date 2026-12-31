package kr.co.teeq.api.admin.application.controller;

import com.chuseok22.logging.annotation.LogMonitoring;
import io.swagger.v3.oas.annotations.Hidden;
import java.util.UUID;
import kr.co.teeq.api.blog.application.dto.response.BlogPostAdminPageResponse;
import kr.co.teeq.api.blog.application.service.BlogPostCommandService;
import kr.co.teeq.api.blog.application.service.BlogPostQueryService;
import kr.co.teeq.api.blog.core.constant.BlogPostCategory;
import kr.co.teeq.api.blog.core.constant.BlogPostStatus;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.util.UriComponentsBuilder;

/**
 * 소개 사이트 블로그 글 화면. 목록, 새 글 만들기, 편집, 삭제를 다룬다.
 * 편집 화면의 저장·발행·업로드는 에디터가 관리자 API({@code /api/admin/blog-posts})로 보낸다.
 */
@Hidden
@Controller
@RequiredArgsConstructor
@RequestMapping("/admin/blog-posts")
public class AdminBlogPostController {

    private static final String BLOG_POSTS_PATH = "/admin/blog-posts";

    private final BlogPostQueryService blogPostQueryService;
    private final BlogPostCommandService blogPostCommandService;

    @LogMonitoring
    @GetMapping
    public String blogPosts(@RequestParam(required = false) BlogPostStatus status, Pageable pageable, Model model) {
        BlogPostAdminPageResponse result = blogPostQueryService.searchForAdmin(status, clampPage(pageable));

        long totalPages = (result.totalElements() + result.size() - 1) / result.size();
        model.addAttribute("statusFilter", status);
        model.addAttribute("statuses", BlogPostStatus.values());
        model.addAttribute("result", result);
        model.addAttribute("currentPageNumber", result.page() + 1);
        model.addAttribute("totalPages", Math.max(totalPages, 1));
        if (result.page() > 0) {
            model.addAttribute("previousPageUrl", pageUrl(status, result.page() - 1, result.size()));
        }
        if (result.page() + 1 < totalPages) {
            model.addAttribute("nextPageUrl", pageUrl(status, result.page() + 1, result.size()));
        }
        return "admin/blog-posts";
    }

    // 자동 임시저장이 저장할 대상이 있도록 빈 임시저장 글을 먼저 만든다
    @LogMonitoring
    @PostMapping
    public String create() {
        return "redirect:" + BLOG_POSTS_PATH + "/" + blogPostCommandService.createDraft();
    }

    @LogMonitoring
    @GetMapping("/{blog-post-id}")
    public String edit(@PathVariable("blog-post-id") UUID blogPostId, Model model) {
        model.addAttribute("blogPost", blogPostQueryService.getForAdmin(blogPostId));
        model.addAttribute("categories", BlogPostCategory.values());
        return "admin/blog-post-edit";
    }

    @LogMonitoring
    @PostMapping("/{blog-post-id}/delete")
    public String delete(@PathVariable("blog-post-id") UUID blogPostId) {
        blogPostCommandService.delete(blogPostId);
        return "redirect:" + BLOG_POSTS_PATH;
    }

    // page * size가 int 범위를 넘으면 조회 오프셋이 넘쳐 500이 되므로, 넘치지 않는 마지막 페이지로 줄인다
    private Pageable clampPage(Pageable pageable) {
        int size = pageable.getPageSize();
        return PageRequest.of(Math.min(pageable.getPageNumber(), Integer.MAX_VALUE / size), size);
    }

    private String pageUrl(BlogPostStatus status, int page, int size) {
        UriComponentsBuilder builder = UriComponentsBuilder.fromPath(BLOG_POSTS_PATH);
        if (status != null) {
            builder.queryParam("status", status.name());
        }
        return builder.queryParam("page", page).queryParam("size", size).build().encode().toUriString();
    }

}
