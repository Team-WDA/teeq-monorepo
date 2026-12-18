package kr.co.teeq.api.member.application.service;

import java.util.UUID;
import kr.co.teeq.api.common.core.exception.CustomException;
import kr.co.teeq.api.common.core.exception.ErrorCode;
import kr.co.teeq.api.member.core.entity.Member;
import kr.co.teeq.api.member.core.repository.MemberRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class MemberInternalService {

    private final MemberRepository memberRepository;

    // 내부 계정 여부를 목표 값으로 맞춘다. 이미 그 값이면 결과가 같아 반복 요청에도 안전하다
    @Transactional
    public void changeInternal(UUID memberId, boolean internal) {
        Member member = memberRepository.findByIdAndDeletedFalse(memberId)
            .orElseThrow(() -> new CustomException(ErrorCode.MEMBER_NOT_FOUND));
        if (internal) {
            member.markInternal();
        } else {
            member.unmarkInternal();
        }
    }

}
