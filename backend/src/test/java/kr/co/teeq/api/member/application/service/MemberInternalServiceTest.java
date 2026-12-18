package kr.co.teeq.api.member.application.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.BDDMockito.given;

import java.util.Optional;
import java.util.UUID;
import kr.co.teeq.api.common.core.exception.CustomException;
import kr.co.teeq.api.common.core.exception.ErrorCode;
import kr.co.teeq.api.member.core.constant.LoginType;
import kr.co.teeq.api.member.core.entity.Member;
import kr.co.teeq.api.member.core.repository.MemberRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

@ExtendWith(MockitoExtension.class)
class MemberInternalServiceTest {

    private static final UUID MEMBER_ID = UUID.fromString("0198a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b");

    @Mock
    private MemberRepository memberRepository;

    private MemberInternalService memberInternalService;

    @BeforeEach
    void setUp() {
        memberInternalService = new MemberInternalService(memberRepository);
    }

    @Test
    void changeInternal_true_marksInternal() {
        Member member = Member.createMember(LoginType.APPLE, "social-id", "a@b.c", "소연");
        given(memberRepository.findByIdAndDeletedFalse(MEMBER_ID)).willReturn(Optional.of(member));

        memberInternalService.changeInternal(MEMBER_ID, true);

        assertThat(member.isInternal()).isTrue();
    }

    @Test
    void changeInternal_false_unmarksInternal() {
        Member member = Member.createMember(LoginType.APPLE, "social-id", "a@b.c", "소연");
        member.markInternal();
        given(memberRepository.findByIdAndDeletedFalse(MEMBER_ID)).willReturn(Optional.of(member));

        memberInternalService.changeInternal(MEMBER_ID, false);

        assertThat(member.isInternal()).isFalse();
    }

    @Test
    void changeInternal_sameValueTwice_staysSame() {
        Member member = Member.createMember(LoginType.APPLE, "social-id", "a@b.c", "소연");
        given(memberRepository.findByIdAndDeletedFalse(MEMBER_ID)).willReturn(Optional.of(member));

        memberInternalService.changeInternal(MEMBER_ID, true);
        memberInternalService.changeInternal(MEMBER_ID, true);

        assertThat(member.isInternal()).isTrue();
    }

    @Test
    void changeInternal_unknownMember_throwsMemberNotFound() {
        given(memberRepository.findByIdAndDeletedFalse(MEMBER_ID)).willReturn(Optional.empty());

        assertThatThrownBy(() -> memberInternalService.changeInternal(MEMBER_ID, true))
            .isInstanceOf(CustomException.class)
            .extracting(exception -> ((CustomException) exception).getErrorCode())
            .isEqualTo(ErrorCode.MEMBER_NOT_FOUND);
    }

}
