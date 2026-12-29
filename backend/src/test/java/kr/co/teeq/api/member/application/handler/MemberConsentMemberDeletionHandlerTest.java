package kr.co.teeq.api.member.application.handler;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.BDDMockito.given;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.UUID;
import kr.co.teeq.api.member.core.constant.ConsentType;
import kr.co.teeq.api.member.core.constant.LoginType;
import kr.co.teeq.api.member.core.entity.Member;
import kr.co.teeq.api.member.core.entity.MemberConsent;
import kr.co.teeq.api.member.core.event.MemberDeletedEvent;
import kr.co.teeq.api.member.core.repository.MemberConsentRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

@ExtendWith(MockitoExtension.class)
class MemberConsentMemberDeletionHandlerTest {

    private static final UUID MEMBER_ID = UUID.fromString("0198a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b");
    private static final Instant NOW = Instant.parse("2026-12-29T03:00:00Z");

    @Mock
    private MemberConsentRepository memberConsentRepository;

    @Test
    void handle_softDeletesAllActiveConsents() {
        Member member = Member.createMember(LoginType.APPLE, "social-id", "a@b.c", "소연");
        List<MemberConsent> consents = List.of(
            MemberConsent.of(member, ConsentType.SERVICE_TERMS, "2.0", NOW),
            MemberConsent.of(member, ConsentType.AGE_OVER_FOURTEEN, null, NOW));
        given(memberConsentRepository.findByMemberIdAndDeletedFalse(MEMBER_ID)).willReturn(consents);

        new MemberConsentMemberDeletionHandler(memberConsentRepository, Clock.fixed(NOW, ZoneOffset.UTC))
            .handle(new MemberDeletedEvent(MEMBER_ID));

        assertThat(consents).allSatisfy(consent -> {
            assertThat(consent.isDeleted()).isTrue();
            assertThat(consent.getDeletedAt()).isEqualTo(NOW);
        });
    }

}
