package kr.co.teeq.api.blog.application.dto.response;

import java.util.List;

public record BlogPostListResponse(List<BlogPostSummaryResponse> items) {

}
