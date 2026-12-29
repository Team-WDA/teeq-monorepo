package kr.co.teeq.api.member.application.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import kr.co.teeq.api.common.core.exception.CustomException;
import kr.co.teeq.api.common.core.exception.ErrorCode;
import kr.co.teeq.api.member.application.dto.request.MemberConsentItemRequest;
import kr.co.teeq.api.member.application.dto.response.MemberConsentStatusResponse;
import kr.co.teeq.api.member.core.constant.ConsentType;
import kr.co.teeq.api.member.core.constant.LoginType;
import kr.co.teeq.api.member.core.entity.Member;
import kr.co.teeq.api.member.core.entity.MemberConsent;
import kr.co.teeq.api.member.core.repository.MemberConsentRepository;
import kr.co.teeq.api.member.core.repository.MemberRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

@ExtendWith(MockitoExtension.class)
class MemberConsentServiceTest {

    private static final UUID MEMBER_ID = UUID.fromString("0198a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b");
    private static final Instant NOW = Instant.parse("2026-12-29T03:00:00Z");
    private static final Instant EARLIER = Instant.parse("2026-12-01T03:00:00Z");

    @Mock
    private MemberRepository memberRepository;

    @Mock
    private MemberConsentRepository memberConsentRepository;

    private Member member;
    private MemberConsentService memberConsentService;

    @BeforeEach
    void setUp() {
        member = Member.createMember(LoginType.GOOGLE, "uid-1", "soyeon@teeq.com", "소연");
        ReflectionTestUtils.setField(member, "id", MEMBER_ID);
        memberConsentService = new MemberConsentService(memberRepository, memberConsentRepository,
            Clock.fixed(NOW, ZoneOffset.UTC));
    }

    private void stubActiveConsents(MemberConsent... consents) {
        given(memberConsentRepository.findByMemberIdAndDeletedFalse(MEMBER_ID)).willReturn(List.of(consents));
    }

    private void stubLockedMember() {
        given(memberRepository.findWithLockByIdAndDeletedFalse(MEMBER_ID)).willReturn(Optional.of(member));
    }

    private MemberConsent consent(ConsentType consentType, String documentVersion) {
        return MemberConsent.of(member, consentType, documentVersion, EARLIER);
    }

    private List<MemberConsentItemRequest> allItems() {
        return List.of(
            new MemberConsentItemRequest(ConsentType.SERVICE_TERMS, "2.0"),
            new MemberConsentItemRequest(ConsentType.PRIVACY_POLICY, "2.0"),
            new MemberConsentItemRequest(ConsentType.AGE_OVER_FOURTEEN, null),
            new MemberConsentItemRequest(ConsentType.EXTERNAL_AI_TRANSFER, "2.0"));
    }

    @Test
    void getStatus_noRecord_requiresAllTypes() {
        stubActiveConsents();

        MemberConsentStatusResponse status = memberConsentService.getStatus(member);

        assertThat(status.consentRequired()).isTrue();
        assertThat(status.missingConsentTypes()).containsExactly(ConsentType.values());
    }

    @Test
    void getStatus_someRecorded_returnsOnlyMissingTypes() {
        stubActiveConsents(consent(ConsentType.SERVICE_TERMS, "2.0"), consent(ConsentType.PRIVACY_POLICY, "2.0"));

        MemberConsentStatusResponse status = memberConsentService.getStatus(member);

        assertThat(status.consentRequired()).isTrue();
        assertThat(status.missingConsentTypes())
            .containsExactly(ConsentType.AGE_OVER_FOURTEEN, ConsentType.EXTERNAL_AI_TRANSFER);
    }

    // 버전만 바뀐 것으로는 다시 동의받지 않는다
    @Test
    void getStatus_allTypesRecordedWithAnyVersion_isNotRequired() {
        stubActiveConsents(consent(ConsentType.SERVICE_TERMS, "1.0"), consent(ConsentType.PRIVACY_POLICY, "2.0"),
            consent(ConsentType.AGE_OVER_FOURTEEN, null), consent(ConsentType.EXTERNAL_AI_TRANSFER, "3.0"));

        MemberConsentStatusResponse status = memberConsentService.getStatus(member);

        assertThat(status.consentRequired()).isFalse();
        assertThat(status.missingConsentTypes()).isEmpty();
    }

    @Test
    void record_allTypes_savesEachWithClockTimeAndReturnsNotRequired() {
        stubLockedMember();
        stubActiveConsents();

        MemberConsentStatusResponse status = memberConsentService.record(member, allItems());

        ArgumentCaptor<MemberConsent> captor = ArgumentCaptor.forClass(MemberConsent.class);
        verify(memberConsentRepository, times(4)).save(captor.capture());
        assertThat(captor.getAllValues()).allSatisfy(saved -> {
            assertThat(saved.getMember()).isSameAs(member);
            assertThat(saved.getAgreedAt()).isEqualTo(NOW);
        });
        assertThat(captor.getAllValues()).extracting(MemberConsent::getConsentType)
            .containsExactly(ConsentType.values());
        assertThat(captor.getAllValues()).extracting(MemberConsent::getDocumentVersion)
            .containsExactly("2.0", "2.0", null, "2.0");
        assertThat(status.consentRequired()).isFalse();
    }

    @Test
    void record_sameConsentAgain_savesNothing() {
        stubLockedMember();
        stubActiveConsents(consent(ConsentType.SERVICE_TERMS, "2.0"), consent(ConsentType.PRIVACY_POLICY, "2.0"),
            consent(ConsentType.AGE_OVER_FOURTEEN, null), consent(ConsentType.EXTERNAL_AI_TRANSFER, "2.0"));

        MemberConsentStatusResponse status = memberConsentService.record(member, allItems());

        verify(memberConsentRepository, never()).save(any());
        assertThat(status.consentRequired()).isFalse();
    }

    @Test
    void record_newerVersion_addsRowAndKeepsPrevious() {
        MemberConsent previous = consent(ConsentType.SERVICE_TERMS, "1.0");
        stubLockedMember();
        stubActiveConsents(previous);

        memberConsentService.record(member, List.of(new MemberConsentItemRequest(ConsentType.SERVICE_TERMS, "2.0")));

        verify(memberConsentRepository, times(1)).save(any());
        assertThat(previous.isDeleted()).isFalse();
        assertThat(previous.getDocumentVersion()).isEqualTo("1.0");
    }

    @Test
    void record_sameItemTwiceInOneRequest_savesOnce() {
        stubLockedMember();
        stubActiveConsents();
        MemberConsentItemRequest item = new MemberConsentItemRequest(ConsentType.AGE_OVER_FOURTEEN, null);

        MemberConsentStatusResponse status = memberConsentService.record(member, List.of(item, item));

        verify(memberConsentRepository, times(1)).save(any());
        assertThat(status.missingConsentTypes()).doesNotContain(ConsentType.AGE_OVER_FOURTEEN).hasSize(3);
    }

    @Test
    void record_deletedMember_throwsMemberNotFound() {
        given(memberRepository.findWithLockByIdAndDeletedFalse(MEMBER_ID)).willReturn(Optional.empty());

        assertThatThrownBy(() -> memberConsentService.record(member, allItems()))
            .isInstanceOfSatisfying(CustomException.class,
                exception -> assertThat(exception.getErrorCode()).isEqualTo(ErrorCode.MEMBER_NOT_FOUND));
        verify(memberConsentRepository, never()).save(any());
    }

}
