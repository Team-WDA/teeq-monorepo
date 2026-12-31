package kr.co.teeq.api.blog.application.controller;

import com.chuseok22.logging.annotation.LogMonitoring;
import jakarta.validation.Valid;
import java.util.UUID;
import kr.co.teeq.api.blog.application.dto.request.BlogPostStatusUpdateRequest;
import kr.co.teeq.api.blog.application.dto.request.BlogPostUpdateRequest;
import kr.co.teeq.api.blog.application.dto.response.BlogMediaUploadResponse;
import kr.co.teeq.api.blog.application.dto.response.BlogPostAdminResponse;
import kr.co.teeq.api.blog.application.service.BlogMediaService;
import kr.co.teeq.api.blog.application.service.BlogPostCommandService;
import kr.co.teeq.api.blog.application.service.BlogPostQueryService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/admin/blog-posts")
@RequiredArgsConstructor
public class BlogPostAdminController implements BlogPostAdminControllerDocs {

    private final BlogPostCommandService blogPostCommandService;
    private final BlogPostQueryService blogPostQueryService;
    private final BlogMediaService blogMediaService;

    @LogMonitoring
    @PutMapping("/{blog-post-id}")
    public ResponseEntity<BlogPostAdminResponse> update(
        @PathVariable("blog-post-id") UUID blogPostId,
        @Valid @RequestBody BlogPostUpdateRequest request) {
        blogPostCommandService.update(blogPostId, request.toContent());
        return ResponseEntity.ok(blogPostQueryService.getForAdmin(blogPostId));
    }

    @LogMonitoring
    @PatchMapping("/{blog-post-id}/status")
    public ResponseEntity<BlogPostAdminResponse> changeStatus(
        @PathVariable("blog-post-id") UUID blogPostId,
        @Valid @RequestBody BlogPostStatusUpdateRequest request) {
        blogPostCommandService.changeStatus(blogPostId, request.status());
        return ResponseEntity.ok(blogPostQueryService.getForAdmin(blogPostId));
    }

    @LogMonitoring
    @PostMapping("/images")
    public ResponseEntity<BlogMediaUploadResponse> uploadImage(@RequestParam MultipartFile file) {
        return ResponseEntity.status(HttpStatus.CREATED).body(blogMediaService.uploadImage(file));
    }

    @LogMonitoring
    @PostMapping("/videos")
    public ResponseEntity<BlogMediaUploadResponse> uploadVideo(@RequestParam MultipartFile file) {
        return ResponseEntity.status(HttpStatus.CREATED).body(blogMediaService.uploadVideo(file));
    }

}
