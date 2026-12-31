package kr.co.teeq.api.media.core.constant;

import static org.assertj.core.api.Assertions.assertThat;

import java.nio.charset.StandardCharsets;
import org.junit.jupiter.api.Test;

class VideoFormatTest {

    private static byte[] bytes(String latin1) {
        return latin1.getBytes(StandardCharsets.ISO_8859_1);
    }

    @Test
    void detect_mp4AndWebm() {
        assertThat(VideoFormat.detect(bytes("\0\0\0\u0020ftypisom\0\0"))).contains(VideoFormat.MP4);
        assertThat(VideoFormat.detect(bytes("\u001A\u0045\u00DF\u00A3\u0001\u0042\u0082\u0084webm")))
            .contains(VideoFormat.WEBM);
    }

    @Test
    void detect_rejectsQuickTimeMatroskaAndOthers() {
        assertThat(VideoFormat.detect(bytes("\0\0\0\u0014ftypqt  \0\0"))).isEmpty();
        assertThat(VideoFormat.detect(bytes("\u001A\u0045\u00DF\u00A3\u0001\u0042\u0082\u0088matroska"))).isEmpty();
        assertThat(VideoFormat.detect(bytes("hello"))).isEmpty();
        assertThat(VideoFormat.detect(new byte[0])).isEmpty();
    }

}
