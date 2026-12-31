package kr.co.teeq.api.media.core.constant;

import java.nio.charset.StandardCharsets;
import java.util.Arrays;
import java.util.Optional;

/**
 * 미디어로 허용하는 동영상 형식. 브라우저가 바로 재생하는 형식만 받으며, 파일명이 아니라 파일 앞부분으로 판별한다.
 */
public enum VideoFormat {

    MP4("video/mp4", "mp4"),
    WEBM("video/webm", "webm");

    private static final int MP4_SIGNATURE_OFFSET = 4;
    private static final int MP4_BRAND_OFFSET = 8;
    // QuickTime(.mov)도 ftyp으로 시작하지만 재생되지 않는 브라우저가 있어 받지 않는다
    private static final String QUICK_TIME_BRAND = "qt  ";
    private static final byte[] EBML_SIGNATURE = {0x1A, 0x45, (byte) 0xDF, (byte) 0xA3};
    // MKV도 같은 서명을 쓰므로 헤더에 적힌 문서 종류까지 확인한다
    private static final int EBML_HEADER_LENGTH = 64;

    private final String contentType;
    private final String extension;

    VideoFormat(String contentType, String extension) {
        this.contentType = contentType;
        this.extension = extension;
    }

    public String contentType() {
        return contentType;
    }

    public String extension() {
        return extension;
    }

    public static Optional<VideoFormat> detect(byte[] content) {
        return Arrays.stream(values())
            .filter(format -> format.matches(content))
            .findFirst();
    }

    public static Optional<VideoFormat> fromExtension(String extension) {
        return Arrays.stream(values())
            .filter(format -> format.extension.equalsIgnoreCase(extension))
            .findFirst();
    }

    private boolean matches(byte[] content) {
        return switch (this) {
            case MP4 -> "ftyp".equals(textAt(content, MP4_SIGNATURE_OFFSET, 4))
                && !QUICK_TIME_BRAND.equals(textAt(content, MP4_BRAND_OFFSET, 4));
            case WEBM -> content.length >= EBML_SIGNATURE.length
                && Arrays.equals(content, 0, EBML_SIGNATURE.length, EBML_SIGNATURE, 0, EBML_SIGNATURE.length)
                && textAt(content, 0, EBML_HEADER_LENGTH).contains("webm");
        };
    }

    private static String textAt(byte[] content, int offset, int length) {
        if (content.length <= offset) {
            return "";
        }
        int availableLength = Math.min(length, content.length - offset);
        return new String(content, offset, availableLength, StandardCharsets.ISO_8859_1);
    }

}
