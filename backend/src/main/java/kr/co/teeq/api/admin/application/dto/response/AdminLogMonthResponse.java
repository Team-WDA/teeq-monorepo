package kr.co.teeq.api.admin.application.dto.response;

import java.time.YearMonth;
import java.util.List;

/**
 * 관리자 로그 목록의 월별 묶음. 파일은 날짜 내림차순이다.
 */
public record AdminLogMonthResponse(YearMonth yearMonth, List<AdminLogFileResponse> files) {

}
