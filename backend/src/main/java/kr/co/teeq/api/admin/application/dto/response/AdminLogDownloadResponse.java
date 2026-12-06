package kr.co.teeq.api.admin.application.dto.response;

import java.io.InputStream;

/**
 * 관리자 로그 파일 다운로드. 저장된 원본 바이트(압축 파일이면 압축된 채)를 담는다.
 * {@code content}는 호출자(컨트롤러의 응답 쓰기)가 다 쓴 뒤 닫는다.
 */
public record AdminLogDownloadResponse(String fileName, long sizeBytes, boolean compressed, InputStream content) {

}
