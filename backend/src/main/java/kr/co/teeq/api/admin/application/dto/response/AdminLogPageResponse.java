package kr.co.teeq.api.admin.application.dto.response;

import java.time.LocalDate;
import java.util.List;
import kr.co.teeq.api.log.core.constant.LogSource;

/**
 * 관리자 로그 파일의 줄 단위 한 페이지. pageNumber는 0부터 시작한다.
 */
public record AdminLogPageResponse(
    LogSource source,
    LocalDate date,
    String fileName,
    List<String> lines,
    int pageNumber,
    int totalPages,
    long totalLines
) {

}
