package kr.co.teeq.api.admin.application.controller;

import static kr.co.teeq.api.admin.support.AdminTestAuthentication.asAdmin;
import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.not;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.redirectedUrl;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.util.List;
import java.util.UUID;
import kr.co.teeq.api.admin.infrastructure.config.AdminSecurityConfig;
import kr.co.teeq.api.admin.support.AdminSliceTestConfig;
import kr.co.teeq.api.blog.application.controller.BlogPostAdminController;
import kr.co.teeq.api.blog.application.dto.response.BlogMediaUploadResponse;
import kr.co.teeq.api.blog.application.dto.response.BlogPostAdminPageResponse;
import kr.co.teeq.api.blog.application.dto.response.BlogPostAdminResponse;
import kr.co.teeq.api.blog.application.service.BlogMediaService;
import kr.co.teeq.api.blog.application.service.BlogPostCommandService;
import kr.co.teeq.api.blog.application.service.BlogPostQueryService;
import kr.co.teeq.api.blog.core.constant.BlogPostStatus;
import kr.co.teeq.api.blog.core.model.BlogPostContent;
import kr.co.teeq.api.common.application.exception.GlobalExceptionHandler;
import kr.co.teeq.api.member.core.repository.AdminRepository;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.autoconfigure.ImportAutoConfiguration;
import org.springframework.boot.autoconfigure.aop.AopAutoConfiguration;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

/**
 * 블로그 관리자 화면과 에디터가 쓰는 관리자 API를 함께 확인한다.
 */
@WebMvcTest(controllers = {AdminBlogPostController.class, BlogPostAdminController.class})
@ImportAutoConfiguration(AopAutoConfiguration.class)
@ActiveProfiles("test")
@Import({
    AdminSecurityConfig.class,
    AdminSliceTestConfig.class,
    GlobalExceptionHandler.class,
    AdminExceptionHandler.class,
    AdminBlogPostController.class,
    BlogPostAdminController.class
})
class AdminBlogPostControllerTest {

    private static final UUID BLOG_POST_ID = UUID.fromString("0198a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b");
    private static final String PATH = "/admin/blog-posts";
    private static final String API_PATH = "/api/admin/blog-posts";

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private AdminRepository adminRepository;

    @MockitoBean
    private BlogPostQueryService blogPostQueryService;

    @MockitoBean
    private BlogPostCommandService blogPostCommandService;

    @MockitoBean
    private BlogMediaService blogMediaService;

    // 아직 아무것도 고르지 않은 임시저장 글. null 항목이 화면을 깨뜨리지 않아야 한다
    private BlogPostAdminResponse draft(String body) {
        return new BlogPostAdminResponse(BLOG_POST_ID, BlogPostStatus.DRAFT, null, "", "", null, null, null,
            "#e7ffa3", "TeeQ 팀", null, body, Instant.parse("2026-12-31T03:00:00Z"));
    }

    private String requestJson(String slug) {
        return """
            {"slug":"%s","title":" 제목 ","summary":"요약","category":"AI","coverImageKey":null,
             "coverBackgroundColor":"#bbff00","authorName":"TeeQ 팀","publishedDate":null,"body":"<p>본문</p>"}
            """.formatted(slug);
    }

    @Test
    void list_rendersDraftWithoutTitleAndKeepsFilter() throws Exception {
        given(blogPostQueryService.searchForAdmin(eq(BlogPostStatus.DRAFT), any()))
            .willReturn(new BlogPostAdminPageResponse(List.of(draft("")), 0, 20, 21));

        mockMvc.perform(get(PATH).with(asAdmin()).param("status", "DRAFT"))
            .andExpect(status().isOk())
            .andExpect(content().string(containsString("(제목 없음)")))
            .andExpect(content().string(containsString("<option value=\"DRAFT\" selected")))
            .andExpect(content().string(containsString("status=DRAFT&amp;page=1&amp;size=20")));
    }

    @Test
    void create_redirectsToNewDraft() throws Exception {
        given(blogPostCommandService.createDraft()).willReturn(BLOG_POST_ID);

        mockMvc.perform(post(PATH).with(asAdmin()).with(csrf()))
            .andExpect(status().is3xxRedirection())
            .andExpect(redirectedUrl(PATH + "/" + BLOG_POST_ID));
    }

    @Test
    void edit_putsBodyInTextareaEscaped() throws Exception {
        given(blogPostQueryService.getForAdmin(BLOG_POST_ID)).willReturn(draft("<p>본문</p></textarea>"));

        mockMvc.perform(get(PATH + "/" + BLOG_POST_ID).with(asAdmin()))
            .andExpect(status().isOk())
            .andExpect(content().string(containsString("&lt;p&gt;본문&lt;/p&gt;&lt;/textarea&gt;")))
            .andExpect(content().string(not(containsString("<p>본문</p></textarea>"))));
    }

    @Test
    void delete_removesAndRedirectsToList() throws Exception {
        mockMvc.perform(post(PATH + "/" + BLOG_POST_ID + "/delete").with(asAdmin()).with(csrf()))
            .andExpect(redirectedUrl(PATH));

        verify(blogPostCommandService).delete(BLOG_POST_ID);
    }

    @Test
    void apiUpdate_normalizesEmptySlugAndTrimsTitle() throws Exception {
        given(blogPostQueryService.getForAdmin(BLOG_POST_ID)).willReturn(draft("<p>본문</p>"));

        mockMvc.perform(put(API_PATH + "/" + BLOG_POST_ID).with(asAdmin()).with(csrf())
                .contentType(MediaType.APPLICATION_JSON).content(requestJson("")))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.status").value("DRAFT"));

        ArgumentCaptor<BlogPostContent> content = ArgumentCaptor.forClass(BlogPostContent.class);
        verify(blogPostCommandService).update(eq(BLOG_POST_ID), content.capture());
        assertThat(content.getValue().slug()).isNull();
        assertThat(content.getValue().title()).isEqualTo("제목");
    }

    @Test
    void apiUpdate_invalidSlug_returns400Json() throws Exception {
        mockMvc.perform(put(API_PATH + "/" + BLOG_POST_ID).with(asAdmin()).with(csrf())
                .contentType(MediaType.APPLICATION_JSON).content(requestJson("한글 주소")))
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.errorCode").value("INVALID_REQUEST"));

        verifyNoInteractions(blogPostCommandService);
    }

    @Test
    void apiUpdate_withoutLoginOrCsrf_isRejected() throws Exception {
        mockMvc.perform(put(API_PATH + "/" + BLOG_POST_ID).with(csrf())
                .contentType(MediaType.APPLICATION_JSON).content(requestJson("a")))
            .andExpect(status().isUnauthorized());
        mockMvc.perform(put(API_PATH + "/" + BLOG_POST_ID).with(asAdmin())
                .contentType(MediaType.APPLICATION_JSON).content(requestJson("a")))
            .andExpect(status().isForbidden());

        verifyNoInteractions(blogPostCommandService);
    }

    @Test
    void apiUploadImage_returnsKeyAndUrl() throws Exception {
        given(blogMediaService.uploadImage(any())).willReturn(new BlogMediaUploadResponse("a.png", "https://cdn/a.png"));

        mockMvc.perform(multipart(API_PATH + "/images").file(new MockMultipartFile("file", new byte[] {1}))
                .with(asAdmin()).with(csrf()))
            .andExpect(status().isCreated())
            .andExpect(jsonPath("$.url").value("https://cdn/a.png"));
    }

}
