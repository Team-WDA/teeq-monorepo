package kr.co.teeq.api.log.infrastructure.adapter;

import java.io.IOException;
import java.io.InputStream;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.LinkOption;
import java.nio.file.NoSuchFileException;
import java.nio.file.Path;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Stream;
import kr.co.teeq.api.common.core.exception.CustomException;
import kr.co.teeq.api.common.core.exception.ErrorCode;
import kr.co.teeq.api.common.infrastructure.properties.VolumeProperties;
import kr.co.teeq.api.log.core.constant.LogSource;
import kr.co.teeq.api.log.core.model.LogFileEntry;
import kr.co.teeq.api.log.core.model.LogLinePage;
import kr.co.teeq.api.log.core.port.LogFilePort;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

/**
 * 볼륨의 {@code logs} 디렉터리에서 일자별 로그 파일을 찾아 연다.
 * 경로는 항상 {@code {logsDirectory}/{종류 디렉터리}/{yyyy}/{MM}/{파일명}}이며,
 * 종류(enum)와 날짜({@link LocalDate})로만 만들어 사용자 입력 문자열이 경로에 들어가지 않는다.
 */
@Slf4j
@Component
public class VolumeLogFileAdapter implements LogFilePort {

    private static final String LOGS_DIRECTORY_NAME = "logs";
    private static final int LOG_FILE_DEPTH = 3;
    private static final DateTimeFormatter YEAR_FORMATTER = DateTimeFormatter.ofPattern("yyyy");
    private static final DateTimeFormatter MONTH_FORMATTER = DateTimeFormatter.ofPattern("MM");

    private final Path logsDirectory;

    @Autowired
    public VolumeLogFileAdapter(VolumeProperties volumeProperties) {
        this(Path.of(volumeProperties.baseDirectory()).resolve(LOGS_DIRECTORY_NAME));
    }

    VolumeLogFileAdapter(Path logsDirectory) {
        this.logsDirectory = logsDirectory;
    }

    @Override
    public List<LogFileEntry> findFiles(LogSource source) {
        Path sourceDirectory = logsDirectory.resolve(source.directoryName());
        if (!Files.isDirectory(sourceDirectory, LinkOption.NOFOLLOW_LINKS)) {
            return List.of();
        }
        Pattern fileNamePattern = Pattern.compile(
            "^" + Pattern.quote(source.filePrefix()) + "-(\\d{4}-\\d{2}-\\d{2})\\.log(\\.gz)?$");
        Map<LocalDate, LogFileEntry> entriesByDate = new HashMap<>();
        try (Stream<Path> paths = Files.walk(sourceDirectory, LOG_FILE_DEPTH)) {
            paths.filter(path -> Files.isRegularFile(path, LinkOption.NOFOLLOW_LINKS))
                .map(path -> toEntry(source, sourceDirectory, path, fileNamePattern))
                .flatMap(Optional::stream)
                .forEach(entry -> entriesByDate.merge(entry.date(), entry, this::preferPlain));
        } catch (IOException | UncheckedIOException exception) {
            // Files.walk는 순회 중 IO 오류를 UncheckedIOException으로 알린다
            log.error("로그 파일 목록 조회 실패: source={}", source, exception);
            throw new CustomException(ErrorCode.INTERNAL_SERVER_ERROR, exception);
        }
        return entriesByDate.values().stream()
            .sorted(Comparator.comparing(LogFileEntry::date).reversed())
            .toList();
    }

    @Override
    public Optional<LogFileEntry> findFile(LogSource source, LocalDate date) {
        return findRegularFile(source, date, false).or(() -> findRegularFile(source, date, true));
    }

    @Override
    public LogLinePage readLines(LogFileEntry file, int pageNumber, int pageSize) {
        throw new UnsupportedOperationException("readLines 미구현");
    }

    @Override
    public InputStream openRaw(LogFileEntry file) {
        try {
            return Files.newInputStream(pathOf(file.source(), file.date(), file.compressed()),
                LinkOption.NOFOLLOW_LINKS);
        } catch (NoSuchFileException exception) {
            throw new CustomException(ErrorCode.LOG_FILE_NOT_FOUND, exception);
        } catch (IOException exception) {
            log.error("로그 파일 열기 실패: source={}, date={}", file.source(), file.date(), exception);
            throw new CustomException(ErrorCode.INTERNAL_SERVER_ERROR, exception);
        }
    }

    // 파일명 패턴·날짜 파싱·상위 디렉터리(yyyy/MM)가 모두 맞는 파일만 엔트리로 만든다
    private Optional<LogFileEntry> toEntry(LogSource source, Path sourceDirectory, Path path,
        Pattern fileNamePattern) {
        if (sourceDirectory.relativize(path).getNameCount() != LOG_FILE_DEPTH) {
            return Optional.empty();
        }
        String fileName = path.getFileName().toString();
        Matcher matcher = fileNamePattern.matcher(fileName);
        if (!matcher.matches()) {
            return Optional.empty();
        }
        LocalDate date;
        try {
            date = LocalDate.parse(matcher.group(1));
        } catch (DateTimeParseException exception) {
            return Optional.empty();
        }
        Path monthDirectory = path.getParent();
        Path yearDirectory = monthDirectory.getParent();
        if (!monthDirectory.getFileName().toString().equals(date.format(MONTH_FORMATTER))
            || !yearDirectory.getFileName().toString().equals(date.format(YEAR_FORMATTER))) {
            return Optional.empty();
        }
        return Optional.of(newEntry(source, date, path, matcher.group(2) != null));
    }

    private Optional<LogFileEntry> findRegularFile(LogSource source, LocalDate date, boolean compressed) {
        Path path = pathOf(source, date, compressed);
        if (!Files.isRegularFile(path, LinkOption.NOFOLLOW_LINKS)) {
            return Optional.empty();
        }
        return Optional.of(newEntry(source, date, path, compressed));
    }

    private LogFileEntry newEntry(LogSource source, LocalDate date, Path path, boolean compressed) {
        try {
            return new LogFileEntry(source, date, Files.size(path), compressed);
        } catch (IOException exception) {
            log.error("로그 파일 크기 조회 실패: source={}, date={}", source, date, exception);
            throw new CustomException(ErrorCode.INTERNAL_SERVER_ERROR, exception);
        }
    }

    private LogFileEntry preferPlain(LogFileEntry first, LogFileEntry second) {
        return first.compressed() ? second : first;
    }

    private Path pathOf(LogSource source, LocalDate date, boolean compressed) {
        String fileName = new LogFileEntry(source, date, 0L, compressed).fileName();
        return logsDirectory.resolve(source.directoryName())
            .resolve(date.format(YEAR_FORMATTER))
            .resolve(date.format(MONTH_FORMATTER))
            .resolve(fileName);
    }

}
