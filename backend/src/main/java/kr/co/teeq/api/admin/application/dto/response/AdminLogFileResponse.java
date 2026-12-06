package kr.co.teeq.api.admin.application.dto.response;

import java.time.LocalDate;

/**
 * 관리자 로그 목록의 일자별 파일 한 건.
 */
public record AdminLogFileResponse(LocalDate date, String fileName, long sizeBytes, boolean compressed) {

}
