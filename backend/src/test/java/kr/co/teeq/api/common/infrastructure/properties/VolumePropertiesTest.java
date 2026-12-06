package kr.co.teeq.api.common.infrastructure.properties;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;

class VolumePropertiesTest {

    @Test
    void baseDirectory가_null이거나_공백이면_예외() {
        assertThatThrownBy(() -> new VolumeProperties(null))
            .isInstanceOf(IllegalStateException.class);
        assertThatThrownBy(() -> new VolumeProperties(" "))
            .isInstanceOf(IllegalStateException.class);
    }

    @Test
    void baseDirectory가_있으면_그_값을_돌려준다() {
        assertThat(new VolumeProperties("/mnt/teeq").baseDirectory()).isEqualTo("/mnt/teeq");
    }

}
