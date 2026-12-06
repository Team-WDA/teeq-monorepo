package kr.co.teeq.api.log.infrastructure.adapter;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.LocalDate;
import java.util.Arrays;
import java.util.List;
import java.util.stream.IntStream;
import java.util.zip.GZIPOutputStream;
import kr.co.teeq.api.common.core.exception.CustomException;
import kr.co.teeq.api.common.core.exception.ErrorCode;
import kr.co.teeq.api.log.core.constant.LogSource;
import kr.co.teeq.api.log.core.model.LogFileEntry;
import kr.co.teeq.api.log.core.model.LogLinePage;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

class VolumeLogFileAdapterReadLinesTest {

    private static final LocalDate LOG_DATE = LocalDate.of(2026, 12, 6);
    private static final int PAGE_SIZE = 1_000;

    @TempDir
    Path logsDirectory;

    private VolumeLogFileAdapter adapter;

    @BeforeEach
    void setUp() {
        adapter = new VolumeLogFileAdapter(logsDirectory);
    }

    @Test
    void 최신_페이지는_마지막_pageSize줄을_파일_순서대로_돌려준다() throws IOException {
        LogFileEntry file = writePlain(numberedLines(2_500));

        LogLinePage page = adapter.readLines(file, 0, PAGE_SIZE);

        assertThat(page.lines()).containsExactlyElementsOf(numberedLines(2_500).subList(1_500, 2_500));
        assertThat(page.pageNumber()).isZero();
        assertThat(page.totalPages()).isEqualTo(3);
        assertThat(page.totalLines()).isEqualTo(2_500L);
    }

    @Test
    void 이전_페이지는_더_오래된_블록이고_마지막_페이지는_남은_줄만_가진다() throws IOException {
        LogFileEntry file = writePlain(numberedLines(2_500));

        LogLinePage middlePage = adapter.readLines(file, 1, PAGE_SIZE);
        LogLinePage lastPage = adapter.readLines(file, 2, PAGE_SIZE);

        assertThat(middlePage.lines()).containsExactlyElementsOf(numberedLines(2_500).subList(500, 1_500));
        assertThat(lastPage.lines()).containsExactlyElementsOf(numberedLines(2_500).subList(0, 500));
        assertThat(lastPage.pageNumber()).isEqualTo(2);
    }

    @Test
    void gz_파일도_같은_방식으로_읽는다() throws IOException {
        LogFileEntry file = writeGzip(numberedLines(2_500));

        LogLinePage page = adapter.readLines(file, 2, PAGE_SIZE);

        assertThat(page.lines()).containsExactlyElementsOf(numberedLines(2_500).subList(0, 500));
        assertThat(page.totalPages()).isEqualTo(3);
        assertThat(page.totalLines()).isEqualTo(2_500L);
    }

    @Test
    void 범위를_넘은_pageNumber는_마지막_페이지로_보정된다() throws IOException {
        LogFileEntry file = writePlain(numberedLines(2_500));

        LogLinePage page = adapter.readLines(file, 99, PAGE_SIZE);

        assertThat(page.pageNumber()).isEqualTo(2);
        assertThat(page.lines()).containsExactlyElementsOf(numberedLines(2_500).subList(0, 500));
    }

    @Test
    void 음수_pageNumber는_첫_페이지로_보정된다() throws IOException {
        LogFileEntry file = writePlain(numberedLines(2_500));

        LogLinePage page = adapter.readLines(file, -1, PAGE_SIZE);

        assertThat(page.pageNumber()).isZero();
        assertThat(page.lines()).containsExactlyElementsOf(numberedLines(2_500).subList(1_500, 2_500));
    }

    @Test
    void 줄_수가_pageSize의_배수이면_빈_페이지가_추가되지_않는다() throws IOException {
        LogFileEntry file = writePlain(numberedLines(2_000));

        LogLinePage page = adapter.readLines(file, 1, PAGE_SIZE);

        assertThat(page.totalPages()).isEqualTo(2);
        assertThat(page.lines()).containsExactlyElementsOf(numberedLines(2_000).subList(0, 1_000));
    }

    @Test
    void 빈_파일은_totalPages_1과_빈_줄_목록을_돌려준다() throws IOException {
        LogFileEntry file = writePlain(List.of());

        LogLinePage page = adapter.readLines(file, 0, PAGE_SIZE);

        assertThat(page.lines()).isEmpty();
        assertThat(page.pageNumber()).isZero();
        assertThat(page.totalPages()).isEqualTo(1);
        assertThat(page.totalLines()).isZero();
    }

    @Test
    void 마지막_줄에_개행이_없어도_그_줄을_포함하고_CRLF를_줄바꿈으로_처리한다() throws IOException {
        LogFileEntry file = writeBytes("first\r\nsecond\nthird".getBytes(StandardCharsets.UTF_8), false);

        LogLinePage page = adapter.readLines(file, 0, PAGE_SIZE);

        assertThat(page.lines()).containsExactly("first", "second", "third");
        assertThat(page.totalLines()).isEqualTo(3L);
    }

    @Test
    void 한글이_깨지지_않고_잘못된_바이트는_대체_문자로_읽는다() throws IOException {
        ByteArrayOutputStream content = new ByteArrayOutputStream();
        content.write("통화 시작\n".getBytes(StandardCharsets.UTF_8));
        content.write(new byte[]{'a', (byte) 0xFF, 'b', '\n'});
        LogFileEntry file = writeBytes(content.toByteArray(), false);

        LogLinePage page = adapter.readLines(file, 0, PAGE_SIZE);

        assertThat(page.lines()).containsExactly("통화 시작", "a�b");
    }

    @Test
    void 이어_붙인_다중_멤버_gz도_끝까지_읽는다() throws IOException {
        ByteArrayOutputStream twoMembers = new ByteArrayOutputStream();
        twoMembers.write(gzip("one\ntwo\n"));
        twoMembers.write(gzip("three\nfour\n"));
        LogFileEntry file = writeBytes(twoMembers.toByteArray(), true);

        LogLinePage page = adapter.readLines(file, 0, PAGE_SIZE);

        assertThat(page.lines()).containsExactly("one", "two", "three", "four");
        assertThat(page.totalLines()).isEqualTo(4L);
    }

    @Test
    void 손상된_gz는_INTERNAL_SERVER_ERROR로_변환한다() throws IOException {
        LogFileEntry notGzipHeader = writeBytes("not a gzip".getBytes(StandardCharsets.UTF_8), true);

        assertThatThrownBy(() -> adapter.readLines(notGzipHeader, 0, PAGE_SIZE))
            .isInstanceOf(CustomException.class)
            .extracting(exception -> ((CustomException) exception).getErrorCode())
            .isEqualTo(ErrorCode.INTERNAL_SERVER_ERROR);
    }

    @Test
    void 중간이_잘린_gz는_INTERNAL_SERVER_ERROR로_변환한다() throws IOException {
        byte[] complete = gzip(String.join("\n", numberedLines(500)) + "\n");
        byte[] truncated = Arrays.copyOf(complete, complete.length / 2);
        LogFileEntry file = writeBytes(truncated, true);

        assertThatThrownBy(() -> adapter.readLines(file, 0, PAGE_SIZE))
            .isInstanceOf(CustomException.class)
            .extracting(exception -> ((CustomException) exception).getErrorCode())
            .isEqualTo(ErrorCode.INTERNAL_SERVER_ERROR);
    }

    @Test
    void 읽는_도중_파일이_사라지면_LOG_FILE_NOT_FOUND이다() throws IOException {
        LogFileEntry file = writePlain(numberedLines(10));
        Files.delete(pathOf(file));

        assertThatThrownBy(() -> adapter.readLines(file, 0, PAGE_SIZE))
            .isInstanceOf(CustomException.class)
            .extracting(exception -> ((CustomException) exception).getErrorCode())
            .isEqualTo(ErrorCode.LOG_FILE_NOT_FOUND);
    }

    private List<String> numberedLines(int count) {
        return IntStream.rangeClosed(1, count).mapToObj(number -> "line-" + number).toList();
    }

    private LogFileEntry writePlain(List<String> lines) throws IOException {
        String content = lines.isEmpty() ? "" : String.join("\n", lines) + "\n";
        return writeBytes(content.getBytes(StandardCharsets.UTF_8), false);
    }

    private LogFileEntry writeGzip(List<String> lines) throws IOException {
        return writeBytes(gzip(String.join("\n", lines) + "\n"), true);
    }

    private byte[] gzip(String content) throws IOException {
        ByteArrayOutputStream bytes = new ByteArrayOutputStream();
        try (OutputStream gzipStream = new GZIPOutputStream(bytes)) {
            gzipStream.write(content.getBytes(StandardCharsets.UTF_8));
        }
        return bytes.toByteArray();
    }

    private LogFileEntry writeBytes(byte[] content, boolean compressed) throws IOException {
        LogFileEntry file = new LogFileEntry(LogSource.BACKEND, LOG_DATE, content.length, compressed);
        Path path = pathOf(file);
        Files.createDirectories(path.getParent());
        Files.write(path, content);
        return file;
    }

    private Path pathOf(LogFileEntry file) {
        return logsDirectory.resolve("backend").resolve("2026").resolve("12").resolve(file.fileName());
    }

}
