package kr.co.teeq.api.admin.application.dto.response;

import java.time.Year;
import java.util.List;

/**
 * 관리자 로그 목록의 연도별 묶음. 월은 최신순이다.
 */
public record AdminLogYearResponse(Year year, List<AdminLogMonthResponse> months) {

}
