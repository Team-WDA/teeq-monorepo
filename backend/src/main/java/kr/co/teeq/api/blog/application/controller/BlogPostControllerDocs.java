package kr.co.teeq.api.blog.application.controller;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.tags.Tag;
import kr.co.teeq.api.blog.application.dto.response.BlogPostDetailResponse;
import kr.co.teeq.api.blog.application.dto.response.BlogPostListResponse;
import kr.co.teeq.api.common.application.exception.ErrorResponse;
import org.springframework.http.ResponseEntity;

@Tag(name = "블로그", description = "소개 사이트(Behind TeeQ)의 발행된 글 조회")
public interface BlogPostControllerDocs {

    @Operation(summary = "발행된 글 목록 조회",
        description = "인증 없이 호출한다. 발행 상태인 글만 발행일 최신순으로 모두 반환하며 본문은 포함하지 않는다.")
    @ApiResponse(responseCode = "200", description = "조회 성공. 글이 없으면 `items`가 빈 배열")
    ResponseEntity<BlogPostListResponse> getAll();

    @Operation(summary = "발행된 글 상세 조회",
        description = "인증 없이 호출한다. `body`는 관리자 에디터가 만든 HTML이다.")
    @ApiResponses({
        @ApiResponse(responseCode = "200", description = "조회 성공"),
        @ApiResponse(responseCode = "404",
            description = "`BLOG_POST_NOT_FOUND`: 글이 없거나 임시저장·비공개 상태임",
            content = @Content(schema = @Schema(implementation = ErrorResponse.class)))
    })
    ResponseEntity<BlogPostDetailResponse> get(@Parameter(description = "글 주소", example = "cold-start") String slug);

}
