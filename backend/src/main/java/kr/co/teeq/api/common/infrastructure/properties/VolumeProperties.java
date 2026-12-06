package kr.co.teeq.api.common.infrastructure.properties;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * 컨테이너에 마운트된 볼륨 설정.
 *
 * @param baseDirectory 볼륨이 마운트된 기준 디렉터리 경로
 */
@ConfigurationProperties(prefix = "volume")
public record VolumeProperties(String baseDirectory) {

    public VolumeProperties {
        if (baseDirectory == null || baseDirectory.isBlank()) {
            throw new IllegalStateException("volume.base-directory가 비어 있습니다");
        }
    }

}
