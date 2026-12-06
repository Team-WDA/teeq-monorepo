package kr.co.teeq.api.log.infrastructure.adapter;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermissions;
import java.time.LocalDate;
import java.util.List;
import kr.co.teeq.api.common.core.exception.CustomException;
import kr.co.teeq.api.common.core.exception.ErrorCode;
import kr.co.teeq.api.log.core.constant.LogSource;
import kr.co.teeq.api.log.core.model.LogFileEntry;
import org.junit.jupiter.api.Assumptions;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

class VolumeLogFileAdapterTest {

    private static final LocalDate DECEMBER_FIFTH = LocalDate.of(2026, 12, 5);
    private static final LocalDate DECEMBER_SIXTH = LocalDate.of(2026, 12, 6);
    private static final LocalDate NOVEMBER_THIRTIETH = LocalDate.of(2026, 11, 30);

    @TempDir
    Path logsDirectory;

    private VolumeLogFileAdapter adapter;

    @BeforeEach
    void setUp() {
        adapter = new VolumeLogFileAdapter(logsDirectory);
    }

    @Test
    void findFiles는_날짜_내림차순으로_log와_gz를_모두_돌려준다() throws IOException {
        createFile("backend", "2026", "11", "teeq-backend-2026-11-30.log.gz", "a");
        createFile("backend", "2026", "12", "teeq-backend-2026-12-06.log", "bb");
        createFile("backend", "2026", "12", "teeq-backend-2026-12-05.log.gz", "ccc");

        List<LogFileEntry> files = adapter.findFiles(LogSource.BACKEND);

        assertThat(files).containsExactly(
            new LogFileEntry(LogSource.BACKEND, DECEMBER_SIXTH, 2L, false),
            new LogFileEntry(LogSource.BACKEND, DECEMBER_FIFTH, 3L, true),
            new LogFileEntry(LogSource.BACKEND, NOVEMBER_THIRTIETH, 1L, true));
    }

    @Test
    void findFiles는_패턴이_다른_파일과_위치가_다른_파일을_무시한다() throws IOException {
        createFile("backend", "2026", "12", "teeq-backend-2026-12-06.log", "ok");
        createFile("backend", "2026", "12", "notes.txt", "x");
        createFile("backend", "2026", "12", "teeq-backend-2026-13-45.log", "x");
        createFile("backend", "2026", "11", "teeq-backend-2026-12-05.log", "x");
        createFile("backend", "2026", "12", "teeq-ai-2026-12-04.log", "x");

        List<LogFileEntry> files = adapter.findFiles(LogSource.BACKEND);

        assertThat(files).extracting(LogFileEntry::date).containsExactly(DECEMBER_SIXTH);
    }

    @Test
    void 같은_날짜에_log와_gz가_모두_있으면_log를_우선한다() throws IOException {
        createFile("backend", "2026", "12", "teeq-backend-2026-12-05.log.gz", "gz");
        createFile("backend", "2026", "12", "teeq-backend-2026-12-05.log", "plain");

        List<LogFileEntry> files = adapter.findFiles(LogSource.BACKEND);

        assertThat(files).containsExactly(new LogFileEntry(LogSource.BACKEND, DECEMBER_FIFTH, 5L, false));
        assertThat(adapter.findFile(LogSource.BACKEND, DECEMBER_FIFTH))
            .contains(new LogFileEntry(LogSource.BACKEND, DECEMBER_FIFTH, 5L, false));
    }

    @Test
    void 종류_디렉터리가_없으면_빈_목록을_돌려준다() throws IOException {
        createFile("backend", "2026", "12", "teeq-backend-2026-12-06.log", "ok");

        assertThat(adapter.findFiles(LogSource.AI)).isEmpty();
    }

    @Test
    void 심볼릭_링크_파일은_목록에서_제외한다() throws IOException {
        Path target = createFile("backend", "2026", "12", "teeq-backend-2026-12-06.log", "ok");
        Path link = logsDirectory.resolve("backend/2026/12/teeq-backend-2026-12-05.log");
        try {
            Files.createSymbolicLink(link, target);
        } catch (UnsupportedOperationException | IOException exception) {
            Assumptions.assumeTrue(false, "심볼릭 링크를 만들 수 없는 환경");
        }

        List<LogFileEntry> files = adapter.findFiles(LogSource.BACKEND);

        assertThat(files).extracting(LogFileEntry::date).containsExactly(DECEMBER_SIXTH);
    }

    @Test
    void findFiles는_순회_중_읽을_수_없는_디렉터리를_만나면_INTERNAL_SERVER_ERROR를_던진다() throws IOException {
        createFile("backend", "2026", "12", "teeq-backend-2026-12-06.log", "ok");
        Path unreadableDirectory = logsDirectory.resolve("backend/2026/12");
        Files.setPosixFilePermissions(unreadableDirectory, PosixFilePermissions.fromString("---------"));
        try {
            Assumptions.assumeFalse(Files.isReadable(unreadableDirectory), "권한이 적용되지 않는 환경(root 등)");

            assertThatThrownBy(() -> adapter.findFiles(LogSource.BACKEND))
                .isInstanceOfSatisfying(CustomException.class,
                    exception -> assertThat(exception.getErrorCode()).isEqualTo(ErrorCode.INTERNAL_SERVER_ERROR));
        } finally {
            Files.setPosixFilePermissions(unreadableDirectory, PosixFilePermissions.fromString("rwx------"));
        }
    }

    @Test
    void findFile은_존재하면_엔트리를_없으면_빈_Optional을_돌려준다() throws IOException {
        createFile("ai", "2026", "12", "teeq-ai-2026-12-05.log.gz", "abcd");

        assertThat(adapter.findFile(LogSource.AI, DECEMBER_FIFTH))
            .contains(new LogFileEntry(LogSource.AI, DECEMBER_FIFTH, 4L, true));
        assertThat(adapter.findFile(LogSource.AI, DECEMBER_SIXTH)).isEmpty();
        assertThat(adapter.findFile(LogSource.BACKEND, DECEMBER_FIFTH)).isEmpty();
    }

    @Test
    void openRaw는_파일_원본_바이트를_그대로_돌려준다() throws IOException {
        byte[] compressed = {0x1f, (byte) 0x8b, 0x08, 0x00, 0x7f};
        Path file = logsDirectory.resolve("backend/2026/12/teeq-backend-2026-12-05.log.gz");
        Files.createDirectories(file.getParent());
        Files.write(file, compressed);
        LogFileEntry entry = new LogFileEntry(LogSource.BACKEND, DECEMBER_FIFTH, compressed.length, true);

        try (InputStream inputStream = adapter.openRaw(entry)) {
            assertThat(inputStream.readAllBytes()).isEqualTo(compressed);
        }
    }

    @Test
    void openRaw는_파일이_없으면_LOG_FILE_NOT_FOUND를_던진다() {
        LogFileEntry entry = new LogFileEntry(LogSource.BACKEND, DECEMBER_FIFTH, 0L, false);

        assertThatThrownBy(() -> adapter.openRaw(entry))
            .isInstanceOfSatisfying(CustomException.class,
                exception -> assertThat(exception.getErrorCode()).isEqualTo(ErrorCode.LOG_FILE_NOT_FOUND));
    }

    @Test
    void 월_디렉터리가_심볼릭_링크이면_찾기와_열기가_모두_파일_없음으로_처리한다() throws IOException {
        Path realMonth = logsDirectory.resolve("elsewhere/12");
        Files.createDirectories(realMonth);
        Files.writeString(realMonth.resolve("teeq-backend-2026-12-05.log"), "secret");
        createDirectoryLink(logsDirectory.resolve("backend/2026/12"), realMonth);

        assertSymlinkedAncestorIsHidden();
    }

    @Test
    void 종류_디렉터리가_심볼릭_링크이면_찾기와_열기가_모두_파일_없음으로_처리한다() throws IOException {
        Path realSource = logsDirectory.resolve("elsewhere");
        Files.createDirectories(realSource.resolve("2026/12"));
        Files.writeString(realSource.resolve("2026/12/teeq-backend-2026-12-05.log"), "secret");
        createDirectoryLink(logsDirectory.resolve("backend"), realSource);

        assertSymlinkedAncestorIsHidden();
    }

    @Test
    void 파일_크기를_읽기_전에_파일이_사라지면_빈_Optional을_돌려준다() {
        Path vanished = logsDirectory.resolve("backend/2026/12/teeq-backend-2026-12-05.log");

        assertThat(adapter.newEntry(LogSource.BACKEND, DECEMBER_FIFTH, vanished, false)).isEmpty();
    }

    private void assertSymlinkedAncestorIsHidden() {
        LogFileEntry entry = new LogFileEntry(LogSource.BACKEND, DECEMBER_FIFTH, 6L, false);

        assertThat(adapter.findFile(LogSource.BACKEND, DECEMBER_FIFTH)).isEmpty();
        assertThat(adapter.findFiles(LogSource.BACKEND)).isEmpty();
        assertThatThrownBy(() -> adapter.openRaw(entry))
            .isInstanceOfSatisfying(CustomException.class,
                exception -> assertThat(exception.getErrorCode()).isEqualTo(ErrorCode.LOG_FILE_NOT_FOUND));
        assertThatThrownBy(() -> adapter.readLines(entry, 0, 1_000))
            .isInstanceOfSatisfying(CustomException.class,
                exception -> assertThat(exception.getErrorCode()).isEqualTo(ErrorCode.LOG_FILE_NOT_FOUND));
    }

    private void createDirectoryLink(Path link, Path target) throws IOException {
        Files.createDirectories(link.getParent());
        try {
            Files.createSymbolicLink(link, target);
        } catch (UnsupportedOperationException | IOException exception) {
            Assumptions.assumeTrue(false, "심볼릭 링크를 만들 수 없는 환경");
        }
    }

    private Path createFile(String source, String year, String month, String fileName, String content)
        throws IOException {
        Path file = logsDirectory.resolve(source).resolve(year).resolve(month).resolve(fileName);
        Files.createDirectories(file.getParent());
        return Files.writeString(file, content);
    }

}
