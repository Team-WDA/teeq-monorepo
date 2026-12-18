package kr.co.teeq.api.admin.application.view;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

class SettingKeyDisplayNameTest {

    @Test
    void of_callMaxSecondsPerDay_returnsNewMemberLabel() {
        assertThat(SettingKeyDisplayName.of("CALL_MAX_SECONDS_PER_DAY")).isEqualTo("신규 회원 기본 하루 통화 한도(초)");
    }
}
