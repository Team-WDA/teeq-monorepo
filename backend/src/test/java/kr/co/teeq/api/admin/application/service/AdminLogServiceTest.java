package kr.co.teeq.api.admin.application.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

import java.io.ByteArrayInputStream;
import java.io.InputStream;
import java.time.LocalDate;
import java.time.Year;
import java.time.YearMonth;
import java.util.List;
import java.util.Optional;
import kr.co.teeq.api.admin.application.dto.response.AdminLogDownloadResponse;
import kr.co.teeq.api.admin.application.dto.response.AdminLogFileResponse;
import kr.co.teeq.api.admin.application.dto.response.AdminLogListResponse;
import kr.co.teeq.api.admin.application.dto.response.AdminLogMonthResponse;
import kr.co.teeq.api.admin.application.dto.response.AdminLogPageResponse;
import kr.co.teeq.api.admin.application.dto.response.AdminLogYearResponse;
import kr.co.teeq.api.common.core.exception.CustomException;
import kr.co.teeq.api.common.core.exception.ErrorCode;
import kr.co.teeq.api.log.core.constant.LogSource;
import kr.co.teeq.api.log.core.model.LogFileEntry;
import kr.co.teeq.api.log.core.model.LogLinePage;
import kr.co.teeq.api.log.core.port.LogFilePort;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

@ExtendWith(MockitoExtension.class)
class AdminLogServiceTest {

    private static final LocalDate DATE = LocalDate.of(2026, 12, 5);

    @Mock
    private LogFilePort logFilePort;
    @InjectMocks
    private AdminLogService service;

    @Test
    void 목록은_연_월로_묶고_연_월_파일을_최신순으로_정렬한다() {
        given(logFilePort.findFiles(LogSource.BACKEND)).willReturn(List.of(
            entry(LocalDate.of(2026, 12, 5), 100L, false),
            entry(LocalDate.of(2026, 12, 4), 200L, true),
            entry(LocalDate.of(2026, 11, 30), 300L, true),
            entry(LocalDate.of(2025, 12, 31), 400L, true)));

        AdminLogListResponse response = service.getFileList(LogSource.BACKEND);

        assertThat(response.source()).isEqualTo(LogSource.BACKEND);
        assertThat(response.years()).extracting(AdminLogYearResponse::year)
            .containsExactly(Year.of(2026), Year.of(2025));
        List<AdminLogMonthResponse> months2026 = response.years().get(0).months();
        assertThat(months2026).extracting(AdminLogMonthResponse::yearMonth)
            .containsExactly(YearMonth.of(2026, 12), YearMonth.of(2026, 11));
        assertThat(months2026.get(0).files()).containsExactly(
            new AdminLogFileResponse(LocalDate.of(2026, 12, 5), "teeq-backend-2026-12-05.log", 100L, false),
            new AdminLogFileResponse(LocalDate.of(2026, 12, 4), "teeq-backend-2026-12-04.log.gz", 200L, true));
        assertThat(response.years().get(1).months()).hasSize(1);
    }

    @Test
    void 파일이_없으면_years가_빈_목록이다() {
        given(logFilePort.findFiles(LogSource.AI)).willReturn(List.of());

        AdminLogListResponse response = service.getFileList(LogSource.AI);

        assertThat(response.source()).isEqualTo(LogSource.AI);
        assertThat(response.years()).isEmpty();
    }

    @Test
    void 페이지_조회는_PAGE_SIZE로_port를_호출하고_응답으로_옮긴다() {
        LogFileEntry entry = entry(DATE, 100L, false);
        given(logFilePort.findFile(LogSource.BACKEND, DATE)).willReturn(Optional.of(entry));
        given(logFilePort.readLines(entry, 0, 1_000))
            .willReturn(new LogLinePage(List.of("첫 줄", "둘째 줄"), 0, 3, 2_500L));

        AdminLogPageResponse response = service.getPage(LogSource.BACKEND, DATE, 0);

        assertThat(response).isEqualTo(new AdminLogPageResponse(
            LogSource.BACKEND, DATE, "teeq-backend-2026-12-05.log", List.of("첫 줄", "둘째 줄"), 0, 3, 2_500L));
        verify(logFilePort).readLines(entry, 0, AdminLogService.PAGE_SIZE);
    }

    @Test
    void 음수_pageNumber는_INVALID_REQUEST이다() {
        assertThatThrownBy(() -> service.getPage(LogSource.BACKEND, DATE, -1))
            .isInstanceOfSatisfying(CustomException.class,
                exception -> assertThat(exception.getErrorCode()).isEqualTo(ErrorCode.INVALID_REQUEST));
    }

    @Test
    void 없는_일자의_페이지_조회는_LOG_FILE_NOT_FOUND이다() {
        given(logFilePort.findFile(LogSource.BACKEND, DATE)).willReturn(Optional.empty());

        assertThatThrownBy(() -> service.getPage(LogSource.BACKEND, DATE, 0))
            .isInstanceOfSatisfying(CustomException.class,
                exception -> assertThat(exception.getErrorCode()).isEqualTo(ErrorCode.LOG_FILE_NOT_FOUND));
    }

    @Test
    void 다운로드는_파일명과_크기와_압축_여부와_stream을_돌려준다() {
        LogFileEntry entry = entry(DATE, 1_234L, true);
        InputStream stream = new ByteArrayInputStream(new byte[] {1, 2, 3});
        given(logFilePort.findFile(LogSource.BACKEND, DATE)).willReturn(Optional.of(entry));
        given(logFilePort.openRaw(entry)).willReturn(stream);

        AdminLogDownloadResponse response = service.getDownload(LogSource.BACKEND, DATE);

        assertThat(response.fileName()).isEqualTo("teeq-backend-2026-12-05.log.gz");
        assertThat(response.sizeBytes()).isEqualTo(1_234L);
        assertThat(response.compressed()).isTrue();
        assertThat(response.content()).isSameAs(stream);
    }

    @Test
    void 없는_일자의_다운로드는_LOG_FILE_NOT_FOUND이다() {
        given(logFilePort.findFile(LogSource.BACKEND, DATE)).willReturn(Optional.empty());

        assertThatThrownBy(() -> service.getDownload(LogSource.BACKEND, DATE))
            .isInstanceOfSatisfying(CustomException.class,
                exception -> assertThat(exception.getErrorCode()).isEqualTo(ErrorCode.LOG_FILE_NOT_FOUND));
        verify(logFilePort, never()).openRaw(org.mockito.ArgumentMatchers.any());
    }

    private LogFileEntry entry(LocalDate date, long sizeBytes, boolean compressed) {
        return new LogFileEntry(LogSource.BACKEND, date, sizeBytes, compressed);
    }

}
