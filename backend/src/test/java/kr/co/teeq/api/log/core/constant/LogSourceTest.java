package kr.co.teeq.api.log.core.constant;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDate;
import kr.co.teeq.api.log.core.model.LogFileEntry;
import org.junit.jupiter.api.Test;

class LogSourceTest {

    @Test
    void BACKEND는_디렉터리명_backend와_prefix_teeq_backend를_갖는다() {
        assertThat(LogSource.BACKEND.directoryName()).isEqualTo("backend");
        assertThat(LogSource.BACKEND.filePrefix()).isEqualTo("teeq-backend");
    }

    @Test
    void AI는_디렉터리명_ai와_prefix_teeq_ai를_갖는다() {
        assertThat(LogSource.AI.directoryName()).isEqualTo("ai");
        assertThat(LogSource.AI.filePrefix()).isEqualTo("teeq-ai");
    }

    @Test
    void LogFileEntry의_fileName은_압축_여부에_따라_log와_log_gz를_만든다() {
        LocalDate date = LocalDate.of(2026, 12, 5);

        assertThat(new LogFileEntry(LogSource.BACKEND, date, 10L, false).fileName())
            .isEqualTo("teeq-backend-2026-12-05.log");
        assertThat(new LogFileEntry(LogSource.AI, date, 10L, true).fileName())
            .isEqualTo("teeq-ai-2026-12-05.log.gz");
    }

}
