package kr.co.teeq.api.member.application.handler;

import java.time.Clock;
import kr.co.teeq.api.member.core.entity.MemberConsent;
import kr.co.teeq.api.member.core.event.HandlesMemberDeletion;
import kr.co.teeq.api.member.core.event.MemberDeletedEvent;
import kr.co.teeq.api.member.core.repository.MemberConsentRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

/**
 * 회원 삭제 시 동의 기록을 soft delete 한다.
 */
@Component
@RequiredArgsConstructor
@HandlesMemberDeletion(entities = MemberConsent.class)
public class MemberConsentMemberDeletionHandler {

    private final MemberConsentRepository memberConsentRepository;
    private final Clock clock;

    @EventListener
    public void handle(MemberDeletedEvent event) {
        memberConsentRepository.findByMemberIdAndDeletedFalse(event.memberId())
            .forEach(consent -> consent.delete(clock));
    }

}
