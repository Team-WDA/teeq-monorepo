package kr.co.teeq.api.member.core.entity;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.Instant;
import kr.co.teeq.api.member.core.constant.LoginType;
import kr.co.teeq.api.member.core.constant.Role;
import org.junit.jupiter.api.Test;

class MemberTest {

    @Test
    void createMember_createsMemberWithNicknameAndAgreements() {
        Member member = Member.createMember(LoginType.APPLE, "apple-subject", "soyeon@teeq.com", "소연");

        assertThat(member.getNickname()).isEqualTo("소연");
        assertThat(member.getEmail()).isEqualTo("soyeon@teeq.com");
        assertThat(member.getFirebaseUid()).isEqualTo("apple-subject");
        assertThat(member.isServiceTermsAgreed()).isTrue();
        assertThat(member.isPrivacyPolicyAgreed()).isTrue();
        assertThat(member.getLoginType()).isEqualTo(LoginType.APPLE);
        assertThat(member.getRole()).isEqualTo(Role.USER);
    }

    @Test
    void changeNickname_replacesNickname() {
        Member member = Member.createMember(LoginType.GOOGLE, "google-uid", "soyeon@teeq.com", "소연");

        member.changeNickname("민준");

        assertThat(member.getNickname()).isEqualTo("민준");
    }

    @Test
    void markGreeted_recordsLastGreetedAt() {
        Member member = Member.createMember(LoginType.APPLE, "apple-subject", "soyeon@teeq.com", "소연");
        Instant greetedAt = Instant.parse("2026-10-21T01:00:00Z");

        assertThat(member.getLastGreetedAt()).isNull();

        member.markGreeted(greetedAt);

        assertThat(member.getLastGreetedAt()).isEqualTo(greetedAt);
    }

    @Test
    void createMember_newMember_hasNoDailyCallLimit() {
        Member member = Member.createMember(LoginType.APPLE, "uid", "a@b.c", "닉네임");

        assertThat(member.getDailyCallLimitSeconds()).isNull();
    }

    @Test
    void changeDailyCallLimitSeconds_setsAndClearsValue() {
        Member member = Member.createMember(LoginType.APPLE, "uid", "a@b.c", "닉네임");

        member.changeDailyCallLimitSeconds(600);
        assertThat(member.getDailyCallLimitSeconds()).isEqualTo(600);

        member.changeDailyCallLimitSeconds(null);
        assertThat(member.getDailyCallLimitSeconds()).isNull();
    }

}
