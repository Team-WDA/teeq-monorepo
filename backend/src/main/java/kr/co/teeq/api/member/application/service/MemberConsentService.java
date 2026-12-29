package kr.co.teeq.api.member.application.service;

import java.time.Clock;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import kr.co.teeq.api.common.core.exception.CustomException;
import kr.co.teeq.api.common.core.exception.ErrorCode;
import kr.co.teeq.api.member.application.dto.request.MemberConsentItemRequest;
import kr.co.teeq.api.member.application.dto.response.MemberConsentStatusResponse;
import kr.co.teeq.api.member.core.constant.ConsentType;
import kr.co.teeq.api.member.core.entity.Member;
import kr.co.teeq.api.member.core.entity.MemberConsent;
import kr.co.teeq.api.member.core.repository.MemberConsentRepository;
import kr.co.teeq.api.member.core.repository.MemberRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class MemberConsentService {

    private final MemberRepository memberRepository;
    private final MemberConsentRepository memberConsentRepository;
    private final Clock clock;

    @Transactional(readOnly = true)
    public MemberConsentStatusResponse getStatus(Member member) {
        return toStatus(memberConsentRepository.findByMemberIdAndDeletedFalse(member.getId()));
    }

    // 이미 기록된 동의(항목과 버전이 같음)는 건너뛴다. 같은 회원의 동시 요청은 회원 행 잠금으로 직렬화해 중복 저장을 막는다
    @Transactional
    public MemberConsentStatusResponse record(Member authenticatedMember, List<MemberConsentItemRequest> items) {
        Member member = memberRepository.findWithLockByIdAndDeletedFalse(authenticatedMember.getId())
            .orElseThrow(() -> new CustomException(ErrorCode.MEMBER_NOT_FOUND));
        List<MemberConsent> consents =
            new ArrayList<>(memberConsentRepository.findByMemberIdAndDeletedFalse(member.getId()));
        Instant agreedAt = clock.instant();
        for (MemberConsentItemRequest item : items) {
            boolean recorded = consents.stream()
                .anyMatch(consent -> consent.isSameConsent(item.consentType(), item.documentVersion()));
            if (recorded) {
                continue;
            }
            MemberConsent consent = MemberConsent.of(member, item.consentType(), item.documentVersion(), agreedAt);
            memberConsentRepository.save(consent);
            consents.add(consent);
        }
        return toStatus(consents);
    }

    // 문서 버전은 보지 않는다. 항목별로 기록이 하나라도 있으면 동의한 것으로 본다
    private MemberConsentStatusResponse toStatus(List<MemberConsent> consents) {
        List<ConsentType> missingConsentTypes = Arrays.stream(ConsentType.values())
            .filter(consentType -> consents.stream().noneMatch(consent -> consent.getConsentType() == consentType))
            .toList();
        return MemberConsentStatusResponse.from(missingConsentTypes);
    }

}
