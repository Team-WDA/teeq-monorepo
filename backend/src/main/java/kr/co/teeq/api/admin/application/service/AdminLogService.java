package kr.co.teeq.api.admin.application.service;

import java.time.LocalDate;
import java.time.Year;
import java.time.YearMonth;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import java.util.stream.Collectors;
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
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/**
 * 관리자 로그 조회. 볼륨의 일자별 로그 파일을 연·월·일로 묶어 보여 주고, 줄 단위 페이지와 원본 다운로드를 제공한다.
 * DB를 쓰지 않으므로 @Transactional을 붙이지 않는다.
 */
@Service
@RequiredArgsConstructor
public class AdminLogService {

    public static final int PAGE_SIZE = 1_000;

    private final LogFilePort logFilePort;

    public AdminLogListResponse getFileList(LogSource source) {
        Map<Year, Map<YearMonth, List<AdminLogFileResponse>>> grouped = logFilePort.findFiles(source).stream()
            .sorted(Comparator.comparing(LogFileEntry::date).reversed())
            .collect(Collectors.groupingBy(
                entry -> Year.from(entry.date()),
                () -> new TreeMap<>(Comparator.<Year>reverseOrder()),
                Collectors.groupingBy(
                    entry -> YearMonth.from(entry.date()),
                    () -> new TreeMap<>(Comparator.<YearMonth>reverseOrder()),
                    Collectors.mapping(AdminLogService::toFileResponse, Collectors.toList()))));

        List<AdminLogYearResponse> years = grouped.entrySet().stream()
            .map(yearEntry -> new AdminLogYearResponse(yearEntry.getKey(), yearEntry.getValue().entrySet().stream()
                .map(monthEntry -> new AdminLogMonthResponse(monthEntry.getKey(), monthEntry.getValue()))
                .toList()))
            .toList();
        return new AdminLogListResponse(source, years);
    }

    public AdminLogPageResponse getPage(LogSource source, LocalDate date, int pageNumber) {
        if (pageNumber < 0) {
            throw new CustomException(ErrorCode.INVALID_REQUEST);
        }
        LogFileEntry file = findFileOrThrow(source, date);
        LogLinePage page = logFilePort.readLines(file, pageNumber, PAGE_SIZE);
        return new AdminLogPageResponse(source, date, file.fileName(), page.lines(),
            page.pageNumber(), page.totalPages(), page.totalLines());
    }

    /** 파일 존재를 확인한 뒤에만 stream을 열어, 없는 일자에서 stream이 누수되지 않게 한다. */
    public AdminLogDownloadResponse getDownload(LogSource source, LocalDate date) {
        LogFileEntry file = findFileOrThrow(source, date);
        return new AdminLogDownloadResponse(file.fileName(), file.sizeBytes(), file.compressed(),
            logFilePort.openRaw(file));
    }

    private LogFileEntry findFileOrThrow(LogSource source, LocalDate date) {
        return logFilePort.findFile(source, date)
            .orElseThrow(() -> new CustomException(ErrorCode.LOG_FILE_NOT_FOUND));
    }

    private static AdminLogFileResponse toFileResponse(LogFileEntry entry) {
        return new AdminLogFileResponse(entry.date(), entry.fileName(), entry.sizeBytes(), entry.compressed());
    }

}
