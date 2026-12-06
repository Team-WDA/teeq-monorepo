package kr.co.teeq.api.log.core.model;

import java.time.LocalDate;
import kr.co.teeq.api.log.core.constant.LogSource;

/**
 * 일자별 로그 파일 하나의 정보.
 *
 * @param source     로그를 남긴 서버 종류
 * @param date       로그 일자
 * @param sizeBytes  저장된 파일 크기(압축 파일이면 압축된 크기)
 * @param compressed gzip 압축 여부
 */
public record LogFileEntry(LogSource source, LocalDate date, long sizeBytes, boolean compressed) {

    private static final String PLAIN_EXTENSION = ".log";
    private static final String COMPRESSED_EXTENSION = ".log.gz";

    /** {@code {prefix}-{yyyy-MM-dd}.log} 또는 {@code .log.gz} 형태의 파일 이름. */
    public String fileName() {
        return source.filePrefix() + "-" + date + (compressed ? COMPRESSED_EXTENSION : PLAIN_EXTENSION);
    }

}
