package kr.co.teeq.api.admin.application.controller;

import static kr.co.teeq.api.admin.support.AdminTestAuthentication.asAdmin;
import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.not;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.view;

import com.chuseok22.logging.annotation.LogMonitoring;
import java.io.ByteArrayInputStream;
import java.time.LocalDate;
import java.time.Year;
import java.time.YearMonth;
import java.util.List;
import kr.co.teeq.api.admin.application.dto.response.AdminLogDownloadResponse;
import kr.co.teeq.api.admin.application.dto.response.AdminLogFileResponse;
import kr.co.teeq.api.admin.application.dto.response.AdminLogListResponse;
import kr.co.teeq.api.admin.application.dto.response.AdminLogMonthResponse;
import kr.co.teeq.api.admin.application.dto.response.AdminLogPageResponse;
import kr.co.teeq.api.admin.application.dto.response.AdminLogYearResponse;
import kr.co.teeq.api.admin.application.service.AdminLogService;
import kr.co.teeq.api.admin.infrastructure.config.AdminSecurityConfig;
import kr.co.teeq.api.admin.support.AdminSliceTestConfig;
import kr.co.teeq.api.common.application.exception.GlobalExceptionHandler;
import kr.co.teeq.api.common.core.exception.CustomException;
import kr.co.teeq.api.common.core.exception.ErrorCode;
import kr.co.teeq.api.log.core.constant.LogSource;
import kr.co.teeq.api.member.core.repository.AdminRepository;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(controllers = AdminLogController.class)
@ActiveProfiles("test")
@Import({
    AdminSecurityConfig.class,
    AdminSliceTestConfig.class,
    GlobalExceptionHandler.class,
    AdminExceptionHandler.class,
    AdminLogController.class
})
class AdminLogControllerTest {

    private static final String LIST_PATH = "/admin/logs";
    private static final String VIEW_PATH = "/admin/logs/view";
    private static final String DOWNLOAD_PATH = "/admin/logs/download";
    private static final LocalDate LOG_DATE = LocalDate.parse("2026-12-05");

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private AdminRepository adminRepository;

    @MockitoBean
    private AdminLogService adminLogService;

    @Test
    void 목록은_logs_뷰와_연_월_일자_링크를_렌더링한다() throws Exception {
        given(adminLogService.getFileList(LogSource.BACKEND)).willReturn(new AdminLogListResponse(LogSource.BACKEND,
            List.of(new AdminLogYearResponse(Year.of(2026), List.of(new AdminLogMonthResponse(
                YearMonth.of(2026, 12),
                List.of(new AdminLogFileResponse(LOG_DATE, "teeq-backend-2026-12-05.log.gz", 2048, true))))))));

        mockMvc.perform(get(LIST_PATH).with(asAdmin()))
            .andExpect(status().isOk())
            .andExpect(view().name("admin/logs"))
            .andExpect(content().string(containsString("2026")))
            .andExpect(content().string(containsString("2026-12")))
            .andExpect(content().string(containsString("2026-12-05")))
            .andExpect(content().string(containsString("date=2026-12-05")))
            .andExpect(content().string(containsString("/admin/logs/download?source=BACKEND&amp;date=2026-12-05")))
            .andExpect(content().string(containsString(">BE</a>")))
            .andExpect(content().string(containsString(">AI</a>")));

        verify(adminLogService).getFileList(LogSource.BACKEND);
    }

    @Test
    void 로그_파일이_없으면_빈_안내를_보여준다() throws Exception {
        given(adminLogService.getFileList(LogSource.AI)).willReturn(new AdminLogListResponse(LogSource.AI, List.of()));

        mockMvc.perform(get(LIST_PATH).param("source", "AI").with(asAdmin()))
            .andExpect(status().isOk())
            .andExpect(content().string(containsString("로그 파일이 없습니다")));
    }

    @Test
    void source가_잘못되면_400이다() throws Exception {
        mockMvc.perform(get(LIST_PATH).param("source", "FOO").with(asAdmin()))
            .andExpect(status().isBadRequest())
            .andExpect(view().name("admin/error"));

        verify(adminLogService, never()).getFileList(any());
    }

    @Test
    void date_형식이_잘못되면_400이다() throws Exception {
        mockMvc.perform(get(VIEW_PATH).param("source", "BACKEND").param("date", "2026-13-45").with(asAdmin()))
            .andExpect(status().isBadRequest())
            .andExpect(view().name("admin/error"));

        verify(adminLogService, never()).getPage(any(), any(), org.mockito.ArgumentMatchers.anyInt());
    }

    @Test
    void 열람은_줄을_이스케이프해서_렌더링한다() throws Exception {
        given(adminLogService.getPage(LogSource.BACKEND, LOG_DATE, 0))
            .willReturn(page(0, 1, List.of("<script>alert(1)</script>")));

        mockMvc.perform(get(VIEW_PATH).param("source", "BACKEND").param("date", "2026-12-05").with(asAdmin()))
            .andExpect(status().isOk())
            .andExpect(view().name("admin/log-view"))
            .andExpect(content().string(containsString("&lt;script&gt;")))
            .andExpect(content().string(not(containsString("<script>alert(1)</script>"))));
    }

    @Test
    void 열람은_줄을_줄바꿈으로_이어_붙인다() throws Exception {
        given(adminLogService.getPage(LogSource.BACKEND, LOG_DATE, 0)).willReturn(page(0, 1, List.of("첫째", "둘째")));

        mockMvc.perform(get(VIEW_PATH).param("source", "BACKEND").param("date", "2026-12-05").with(asAdmin()))
            .andExpect(status().isOk())
            .andExpect(content().string(containsString("첫째\n둘째")));
    }

    @Test
    void 열람은_이전_다음_링크를_페이지에_맞게_만든다() throws Exception {
        given(adminLogService.getPage(LogSource.BACKEND, LOG_DATE, 1)).willReturn(page(1, 3, List.of("줄")));

        mockMvc.perform(get(VIEW_PATH).param("source", "BACKEND").param("date", "2026-12-05").param("page", "1")
                .with(asAdmin()))
            .andExpect(status().isOk())
            .andExpect(content().string(containsString("이전 (오래된 줄)")))
            .andExpect(content().string(containsString("page=2")))
            .andExpect(content().string(containsString("다음 (최신 줄)")))
            .andExpect(content().string(containsString("page=0")))
            .andExpect(content().string(containsString("2 / 3")))
            .andExpect(content().string(containsString(">BE</a>")))
            .andExpect(content().string(containsString(">AI</a>")))
            .andExpect(content().string(containsString("/admin/logs?source=BACKEND")))
            .andExpect(content().string(containsString("목록으로")));
    }

    @Test
    void 첫_페이지는_최신_줄_링크가_없다() throws Exception {
        given(adminLogService.getPage(LogSource.BACKEND, LOG_DATE, 0)).willReturn(page(0, 3, List.of("줄")));

        mockMvc.perform(get(VIEW_PATH).param("source", "BACKEND").param("date", "2026-12-05").with(asAdmin()))
            .andExpect(status().isOk())
            .andExpect(content().string(containsString("이전 (오래된 줄)")))
            .andExpect(content().string(not(containsString("다음 (최신 줄)"))));
    }

    @Test
    void 마지막_페이지는_오래된_줄_링크가_없다() throws Exception {
        given(adminLogService.getPage(LogSource.BACKEND, LOG_DATE, 2)).willReturn(page(2, 3, List.of("줄")));

        mockMvc.perform(get(VIEW_PATH).param("source", "BACKEND").param("date", "2026-12-05").param("page", "2")
                .with(asAdmin()))
            .andExpect(status().isOk())
            .andExpect(content().string(not(containsString("이전 (오래된 줄)"))))
            .andExpect(content().string(containsString("다음 (최신 줄)")));
    }

    @Test
    void gz_다운로드는_첨부_헤더와_원본_바이트를_돌려준다() throws Exception {
        byte[] bytes = {0x1f, (byte) 0x8b, 0x08, 0x00, 0x01};
        given(adminLogService.getDownload(LogSource.BACKEND, LOG_DATE)).willReturn(new AdminLogDownloadResponse(
            "teeq-backend-2026-12-05.log.gz", bytes.length, true, new ByteArrayInputStream(bytes)));

        mockMvc.perform(get(DOWNLOAD_PATH).param("source", "BACKEND").param("date", "2026-12-05").with(asAdmin()))
            .andExpect(status().isOk())
            .andExpect(header().string("Content-Disposition", containsString("teeq-backend-2026-12-05.log.gz")))
            .andExpect(header().string("Content-Disposition", containsString("attachment")))
            .andExpect(content().contentType("application/gzip"))
            .andExpect(header().longValue("Content-Length", bytes.length))
            .andExpect(content().bytes(bytes));
    }

    @Test
    void log_다운로드는_text_plain이고_Content_Length를_생략한다() throws Exception {
        byte[] bytes = "line\n".getBytes();
        given(adminLogService.getDownload(LogSource.AI, LOG_DATE)).willReturn(new AdminLogDownloadResponse(
            "teeq-ai-2026-12-05.log", bytes.length, false, new ByteArrayInputStream(bytes)));

        mockMvc.perform(get(DOWNLOAD_PATH).param("source", "AI").param("date", "2026-12-05").with(asAdmin()))
            .andExpect(status().isOk())
            .andExpect(content().contentTypeCompatibleWith("text/plain"))
            .andExpect(content().encoding("UTF-8"))
            .andExpect(header().doesNotExist("Content-Length"))
            .andExpect(content().bytes(bytes));
    }

    @Test
    void 다운로드_핸들러는_응답_본문_로깅을_끄도록_선언되어_있다() throws Exception {
        LogMonitoring logMonitoring = AdminLogController.class.getMethod("download", LogSource.class, LocalDate.class)
            .getAnnotation(LogMonitoring.class);

        assertThat(logMonitoring).isNotNull();
        assertThat(logMonitoring.logResult()).isFalse();
    }

    @Test
    void 없는_일자는_404_에러_화면이다() throws Exception {
        given(adminLogService.getPage(LogSource.BACKEND, LOG_DATE, 0))
            .willThrow(new CustomException(ErrorCode.LOG_FILE_NOT_FOUND));

        mockMvc.perform(get(VIEW_PATH).param("source", "BACKEND").param("date", "2026-12-05").with(asAdmin()))
            .andExpect(status().isNotFound())
            .andExpect(view().name("admin/error"));
    }

    @Test
    void 없는_일자의_다운로드도_404_에러_화면이다() throws Exception {
        given(adminLogService.getDownload(LogSource.BACKEND, LOG_DATE))
            .willThrow(new CustomException(ErrorCode.LOG_FILE_NOT_FOUND));

        mockMvc.perform(get(DOWNLOAD_PATH).param("source", "BACKEND").param("date", "2026-12-05").with(asAdmin()))
            .andExpect(status().isNotFound())
            .andExpect(view().name("admin/error"));
    }

    @Test
    void 비로그인은_로그인_화면으로_이동한다() throws Exception {
        mockMvc.perform(get(LIST_PATH))
            .andExpect(status().is3xxRedirection())
            .andExpect(header().string("Location", containsString("/admin/login")));

        verify(adminLogService, never()).getFileList(any());
    }

    private AdminLogPageResponse page(int pageNumber, int totalPages, List<String> lines) {
        return new AdminLogPageResponse(LogSource.BACKEND, LOG_DATE, "teeq-backend-2026-12-05.log", lines,
            pageNumber, totalPages, 2_500);
    }

}
