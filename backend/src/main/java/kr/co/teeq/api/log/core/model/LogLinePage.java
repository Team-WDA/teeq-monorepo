package kr.co.teeq.api.log.core.model;

import java.util.List;

/**
 * 로그 파일을 줄 단위로 나눈 한 페이지.
 *
 * @param lines      페이지에 담긴 줄
 * @param pageNumber 0부터 시작하는 페이지 번호
 * @param totalPages 전체 페이지 수
 * @param totalLines 파일 전체 줄 수
 */
public record LogLinePage(List<String> lines, int pageNumber, int totalPages, long totalLines) {

}
