package kr.co.teeq.api.member.application.controller;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Collections;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import kr.co.teeq.api.auth.infrastructure.config.JwtAccessDeniedHandler;
import kr.co.teeq.api.member.core.constant.LoginType;
import kr.co.teeq.api.auth.infrastructure.config.JwtAuthenticationEntryPoint;
import kr.co.teeq.api.auth.infrastructure.config.JwtProvider;
import kr.co.teeq.api.auth.infrastructure.config.SecurityConfig;
import kr.co.teeq.api.common.application.exception.GlobalExceptionHandler;
import kr.co.teeq.api.member.application.dto.request.MemberConsentItemRequest;
import kr.co.teeq.api.member.application.dto.response.MemberConsentStatusResponse;
import kr.co.teeq.api.member.application.service.MemberConsentService;
import kr.co.teeq.api.member.core.constant.ConsentType;
import kr.co.teeq.api.member.core.entity.Member;
import kr.co.teeq.api.member.core.repository.MemberRepository;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.autoconfigure.ImportAutoConfiguration;
import org.springframework.boot.autoconfigure.aop.AopAutoConfiguration;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.json.JsonCompareMode;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(controllers = MemberConsentController.class)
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
    MemberConsentController.class,
    MemberConsentControllerTest.FixedClockConfig.class
})
class MemberConsentControllerTest {

    private static final UUID MEMBER_ID = UUID.fromString("0198a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b");
    private static final String PATH = "/api/members/me/consents";
    private static final String AGE_BODY = "{\"consents\":[{\"consentType\":\"AGE_OVER_FOURTEEN\"}]}";

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JwtProvider jwtProvider;

    @MockitoBean
    private MemberRepository memberRepository;

    @MockitoBean
    private MemberConsentService memberConsentService;

    private String bearer() {
        Member member = Member.createMember(LoginType.GOOGLE, "google-uid", "soyeon@teeq.com", "소연");
        ReflectionTestUtils.setField(member, "id", MEMBER_ID);
        given(memberRepository.findByIdAndDeletedFalse(MEMBER_ID)).willReturn(Optional.of(member));
        return "Bearer " + jwtProvider.issueAccessToken(MEMBER_ID);
    }

    private void assertInvalidRequest(String body) throws Exception {
        mockMvc.perform(post(PATH).header(HttpHeaders.AUTHORIZATION, bearer())
                .contentType(MediaType.APPLICATION_JSON).content(body))
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.errorCode").value("INVALID_REQUEST"));
        verifyNoInteractions(memberConsentService);
    }

    @Test
    void withoutToken_returns401() throws Exception {
        mockMvc.perform(get(PATH)).andExpect(status().isUnauthorized())
            .andExpect(jsonPath("$.errorCode").value("UNAUTHENTICATED"));
        mockMvc.perform(post(PATH).contentType(MediaType.APPLICATION_JSON).content(AGE_BODY))
            .andExpect(status().isUnauthorized());
        verifyNoInteractions(memberConsentService);
    }

    @Test
    void getStatus_returnsMissingTypes() throws Exception {
        String authorization = bearer();
        given(memberConsentService.getStatus(any())).willReturn(
            new MemberConsentStatusResponse(true, List.of(ConsentType.EXTERNAL_AI_TRANSFER)));

        mockMvc.perform(get(PATH).header(HttpHeaders.AUTHORIZATION, authorization))
            .andExpect(status().isOk())
            .andExpect(content().json(
                "{\"consentRequired\":true,\"missingConsentTypes\":[\"EXTERNAL_AI_TRANSFER\"]}", JsonCompareMode.STRICT));
    }

    @Test
    void record_validBody_returnsStatus() throws Exception {
        given(memberConsentService.record(any(),
            eq(List.of(new MemberConsentItemRequest(ConsentType.AGE_OVER_FOURTEEN, null)))))
            .willReturn(new MemberConsentStatusResponse(false, List.of()));

        mockMvc.perform(post(PATH).header(HttpHeaders.AUTHORIZATION, bearer())
                .contentType(MediaType.APPLICATION_JSON).content(AGE_BODY))
            .andExpect(status().isOk())
            .andExpect(content().json(
                "{\"consentRequired\":false,\"missingConsentTypes\":[]}", JsonCompareMode.STRICT));
    }

    @Test
    void record_invalidBody_returns400() throws Exception {
        assertInvalidRequest("{}");
        assertInvalidRequest("{\"consents\":[]}");
        assertInvalidRequest("{\"consents\":[null]}");
        assertInvalidRequest("{\"consents\":[{\"documentVersion\":\"2.0\"}]}");
        assertInvalidRequest("{\"consents\":[{\"consentType\":\"SERVICE_TERMS\"}]}");
        assertInvalidRequest("{\"consents\":[{\"consentType\":\"SERVICE_TERMS\",\"documentVersion\":\" \"}]}");
        assertInvalidRequest("{\"consents\":[{\"consentType\":\"SERVICE_TERMS\",\"documentVersion\":\""
            + "1".repeat(51) + "\"}]}");
        assertInvalidRequest("{\"consents\":[{\"consentType\":\"AGE_OVER_FOURTEEN\",\"documentVersion\":\"2.0\"}]}");
    }

    // 항목이 늘었는데 상한을 올리지 않으면 첫 요청이 실패한다
    @Test
    void record_acceptsUpToNumberOfConsentTypes() throws Exception {
        int consentTypeCount = ConsentType.values().length;
        given(memberConsentService.record(any(), any()))
            .willReturn(new MemberConsentStatusResponse(false, List.of()));

        mockMvc.perform(post(PATH).header(HttpHeaders.AUTHORIZATION, bearer())
                .contentType(MediaType.APPLICATION_JSON).content(bodyWithConsentCount(consentTypeCount)))
            .andExpect(status().isOk());
    }

    @Test
    void record_moreThanNumberOfConsentTypes_returns400() throws Exception {
        assertInvalidRequest(bodyWithConsentCount(ConsentType.values().length + 1));
    }

    private String bodyWithConsentCount(int count) {
        return "{\"consents\":["
            + String.join(",", Collections.nCopies(count, "{\"consentType\":\"AGE_OVER_FOURTEEN\"}")) + "]}";
    }

    @Test
    void record_unknownConsentType_returnsMalformedRequestBody() throws Exception {
        mockMvc.perform(post(PATH).header(HttpHeaders.AUTHORIZATION, bearer())
                .contentType(MediaType.APPLICATION_JSON).content("{\"consents\":[{\"consentType\":\"UNKNOWN\"}]}"))
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.errorCode").value("MALFORMED_REQUEST_BODY"));
    }

    @TestConfiguration(proxyBeanMethods = false)
    static class FixedClockConfig {

        @Bean
        Clock clock() {
            return Clock.fixed(Instant.parse("2026-10-17T00:00:00Z"), ZoneOffset.UTC);
        }

    }

}
