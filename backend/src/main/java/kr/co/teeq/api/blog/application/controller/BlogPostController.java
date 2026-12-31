package kr.co.teeq.api.blog.application.controller;

import com.chuseok22.logging.annotation.LogMonitoring;
import kr.co.teeq.api.blog.application.dto.response.BlogPostDetailResponse;
import kr.co.teeq.api.blog.application.dto.response.BlogPostListResponse;
import kr.co.teeq.api.blog.application.service.BlogPostQueryService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/blog-posts")
@RequiredArgsConstructor
public class BlogPostController implements BlogPostControllerDocs {

    private final BlogPostQueryService blogPostQueryService;

    @LogMonitoring
    @GetMapping
    public ResponseEntity<BlogPostListResponse> getAll() {
        return ResponseEntity.ok(blogPostQueryService.getPublished());
    }

    @LogMonitoring
    @GetMapping("/{slug}")
    public ResponseEntity<BlogPostDetailResponse> get(@PathVariable String slug) {
        return ResponseEntity.ok(blogPostQueryService.getPublishedBySlug(slug));
    }

}
