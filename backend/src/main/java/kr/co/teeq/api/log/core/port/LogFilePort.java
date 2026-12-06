package kr.co.teeq.api.log.core.port;

import java.io.InputStream;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import kr.co.teeq.api.log.core.constant.LogSource;
import kr.co.teeq.api.log.core.model.LogFileEntry;
import kr.co.teeq.api.log.core.model.LogLinePage;

/**
 * 저장된 일자별 로그 파일에 접근하는 외부 연동 port.
 */
public interface LogFilePort {

    /** 종류별 로그 파일 목록을 날짜 내림차순으로 돌려준다. */
    List<LogFileEntry> findFiles(LogSource source);

    Optional<LogFileEntry> findFile(LogSource source, LocalDate date);

    /** 파일을 줄 단위로 나눠 해당 페이지를 읽는다. 페이지 번호는 0부터 시작한다. */
    LogLinePage readLines(LogFileEntry file, int pageNumber, int pageSize);

    /** 압축 여부와 관계없이 저장된 원본 바이트를 그대로 연다. 호출자가 닫는다. */
    InputStream openRaw(LogFileEntry file);

}
