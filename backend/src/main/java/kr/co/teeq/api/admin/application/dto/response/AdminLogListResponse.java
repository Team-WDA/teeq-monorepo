package kr.co.teeq.api.admin.application.dto.response;

import java.util.List;
import kr.co.teeq.api.log.core.constant.LogSource;

/**
 * 관리자 로그 파일 목록. 연 → 월 → 일 순으로 묶이며 연은 최신순이다.
 */
public record AdminLogListResponse(LogSource source, List<AdminLogYearResponse> years) {

}
