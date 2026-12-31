package kr.co.teeq.api.blog.application.dto.response;

import java.util.List;

public record BlogPostAdminPageResponse(
    List<BlogPostAdminResponse> items,
    int page,
    int size,
    long totalElements
) {

}
