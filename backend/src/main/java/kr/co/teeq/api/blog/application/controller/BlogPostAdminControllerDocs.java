package kr.co.teeq.api.blog.application.controller;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import java.util.UUID;
import kr.co.teeq.api.blog.application.dto.request.BlogPostStatusUpdateRequest;
import kr.co.teeq.api.blog.application.dto.request.BlogPostUpdateRequest;
import kr.co.teeq.api.blog.application.dto.response.BlogMediaUploadResponse;
import kr.co.teeq.api.blog.application.dto.response.BlogPostAdminResponse;
import kr.co.teeq.api.common.application.exception.ErrorResponse;
import org.springframework.http.ResponseEntity;
import org.springframework.web.multipart.MultipartFile;

@Tag(name = "관리자 블로그", description = "관리자 에디터의 글 저장·발행과 파일 업로드(관리자 로그인 세션과 CSRF 토큰 필요)")
public interface BlogPostAdminControllerDocs {

    @Operation(summary = "글 저장",
        description = "글 내용을 모두 덮어쓴다. 임시저장·비공개 글은 빈 항목이 있어도 저장되고, 발행 중인 글은 모든 항목이 있어야 한다.")
    @ApiResponses({
        @ApiResponse(responseCode = "200", description = "저장 성공. 저장된 글 반환"),
        @ApiResponse(responseCode = "400",
            description = "`INVALID_REQUEST`: 길이나 형식이 맞지 않음. `BLOG_POST_INCOMPLETE`: 발행 중인 글의 항목이 비어 있음",
            content = @Content(schema = @Schema(implementation = ErrorResponse.class))),
        @ApiResponse(responseCode = "404", description = "`BLOG_POST_NOT_FOUND`: 글이 없거나 삭제됨",
            content = @Content(schema = @Schema(implementation = ErrorResponse.class))),
        @ApiResponse(responseCode = "409",
            description = "`DUPLICATE_BLOG_POST_SLUG`: 다른 글이 쓰는 주소. `BLOG_POST_SLUG_LOCKED`: 한 번 발행한 글의 주소를 바꾸려 함",
            content = @Content(schema = @Schema(implementation = ErrorResponse.class)))
    })
    ResponseEntity<BlogPostAdminResponse> update(UUID blogPostId, @Valid BlogPostUpdateRequest request);

    @Operation(summary = "글 상태 변경",
        description = "임시저장·비공개 글은 발행으로, 발행 글은 비공개로 바꾼다. 발행할 때 발행일이 비어 있으면 오늘(한국 시간)로 채운다.")
    @ApiResponses({
        @ApiResponse(responseCode = "200", description = "변경 성공. 변경된 글 반환"),
        @ApiResponse(responseCode = "400",
            description = "`INVALID_REQUEST`: 상태가 없음. `BLOG_POST_INCOMPLETE`: 발행에 필요한 항목이 비어 있음",
            content = @Content(schema = @Schema(implementation = ErrorResponse.class))),
        @ApiResponse(responseCode = "404", description = "`BLOG_POST_NOT_FOUND`: 글이 없거나 삭제됨",
            content = @Content(schema = @Schema(implementation = ErrorResponse.class))),
        @ApiResponse(responseCode = "409", description = "`STATE_CONFLICT`: 허용하지 않는 상태 변경",
            content = @Content(schema = @Schema(implementation = ErrorResponse.class)))
    })
    ResponseEntity<BlogPostAdminResponse> changeStatus(UUID blogPostId, @Valid BlogPostStatusUpdateRequest request);

    @Operation(summary = "이미지 업로드", description = "표지와 본문 이미지. JPEG, PNG, WebP 10MB 이하.")
    @ApiResponses({
        @ApiResponse(responseCode = "201", description = "업로드 성공"),
        @ApiResponse(responseCode = "400", description = "`BLOG_IMAGE_INVALID`: 지원하지 않는 형식",
            content = @Content(schema = @Schema(implementation = ErrorResponse.class))),
        @ApiResponse(responseCode = "413", description = "`BLOG_IMAGE_TOO_LARGE`: 10MB 초과",
            content = @Content(schema = @Schema(implementation = ErrorResponse.class)))
    })
    ResponseEntity<BlogMediaUploadResponse> uploadImage(MultipartFile file);

    @Operation(summary = "동영상 업로드", description = "본문 동영상. MP4, WebM 50MB 이하.")
    @ApiResponses({
        @ApiResponse(responseCode = "201", description = "업로드 성공"),
        @ApiResponse(responseCode = "400", description = "`BLOG_VIDEO_INVALID`: 지원하지 않는 형식",
            content = @Content(schema = @Schema(implementation = ErrorResponse.class))),
        @ApiResponse(responseCode = "413", description = "`BLOG_VIDEO_TOO_LARGE`: 50MB 초과",
            content = @Content(schema = @Schema(implementation = ErrorResponse.class)))
    })
    ResponseEntity<BlogMediaUploadResponse> uploadVideo(MultipartFile file);

}
