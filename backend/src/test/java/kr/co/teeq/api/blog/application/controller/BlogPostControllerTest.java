package kr.co.teeq.api.blog.application.controller;

import static org.mockito.BDDMockito.given;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.List;
import kr.co.teeq.api.auth.infrastructure.config.JwtAccessDeniedHandler;
import kr.co.teeq.api.auth.infrastructure.config.JwtAuthenticationEntryPoint;
import kr.co.teeq.api.auth.infrastructure.config.JwtProvider;
import kr.co.teeq.api.auth.infrastructure.config.SecurityConfig;
import kr.co.teeq.api.blog.application.dto.response.BlogPostDetailResponse;
import kr.co.teeq.api.blog.application.dto.response.BlogPostListResponse;
import kr.co.teeq.api.blog.application.dto.response.BlogPostSummaryResponse;
import kr.co.teeq.api.blog.application.service.BlogPostQueryService;
import kr.co.teeq.api.blog.core.constant.BlogPostCategory;
import kr.co.teeq.api.common.application.exception.GlobalExceptionHandler;
import kr.co.teeq.api.common.core.exception.CustomException;
import kr.co.teeq.api.common.core.exception.ErrorCode;
import kr.co.teeq.api.member.core.repository.MemberRepository;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.autoconfigure.ImportAutoConfiguration;
import org.springframework.boot.autoconfigure.aop.AopAutoConfiguration;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(controllers = BlogPostController.class)
// 컨트롤러가 Docs 인터페이스를 구현하므로 클래스 기반 프록시(AopAutoConfiguration)가 있어야 매핑이 잡힌다
@ImportAutoConfiguration(AopAutoConfiguration.class)
@ActiveProfiles("test")
@TestPropertySource(properties = {
    "jwt.secret-key=security-slice-dummy-secret-key-0123456789-abcdefghijklmnopqrstuvwxyz-ABCDEFG",
    "jwt.access-exp-millis=3600000",
    "jwt.refresh-exp-millis=7200000",
    "jwt.issuer=test-issuer"
})
@Import({
    SecurityConfig.class,
    JwtProvider.class,
    JwtAuthenticationEntryPoint.class,
    JwtAccessDeniedHandler.class,
    GlobalExceptionHandler.class,
    BlogPostController.class,
    BlogPostControllerTest.FixedClockConfig.class
})
class BlogPostControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private MemberRepository memberRepository;

    @MockitoBean
    private BlogPostQueryService blogPostQueryService;

    @Test
    void getAll_withoutAuthorization_returnsItemsWithoutBody() throws Exception {
        given(blogPostQueryService.getPublished()).willReturn(new BlogPostListResponse(List.of(
            new BlogPostSummaryResponse("cold-start", "제목", "요약", BlogPostCategory.DEVELOPMENT,
                "https://cdn/a.png", "#1a1a1a", "TeeQ 팀", LocalDate.of(2026, 12, 31)))));

        mockMvc.perform(get("/api/blog-posts"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.items[0].slug").value("cold-start"))
            .andExpect(jsonPath("$.items[0].category").value("DEVELOPMENT"))
            .andExpect(jsonPath("$.items[0].publishedDate").value("2026-12-31"))
            .andExpect(jsonPath("$.items[0].body").doesNotExist());
    }

    @Test
    void get_withoutAuthorization_returnsBodyHtml() throws Exception {
        given(blogPostQueryService.getPublishedBySlug("cold-start")).willReturn(new BlogPostDetailResponse(
            "cold-start", "제목", "요약", BlogPostCategory.AI, "https://cdn/a.png", "#1a1a1a", "TeeQ 팀",
            LocalDate.of(2026, 12, 31), "<p>본문</p>"));

        mockMvc.perform(get("/api/blog-posts/cold-start"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.body").value("<p>본문</p>"));
    }

    @Test
    void get_notPublished_returns404() throws Exception {
        given(blogPostQueryService.getPublishedBySlug("draft"))
            .willThrow(new CustomException(ErrorCode.BLOG_POST_NOT_FOUND));

        mockMvc.perform(get("/api/blog-posts/draft"))
            .andExpect(status().isNotFound())
            .andExpect(jsonPath("$.errorCode").value("BLOG_POST_NOT_FOUND"));
    }

    @TestConfiguration
    static class FixedClockConfig {

        @Bean
        Clock clock() {
            return Clock.fixed(Instant.parse("2026-12-31T00:00:00Z"), ZoneOffset.UTC);
        }

    }

}
