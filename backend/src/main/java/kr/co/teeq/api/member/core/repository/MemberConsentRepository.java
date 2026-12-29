package kr.co.teeq.api.member.core.repository;

import java.util.List;
import java.util.UUID;
import kr.co.teeq.api.member.core.entity.MemberConsent;
import org.springframework.data.jpa.repository.JpaRepository;

public interface MemberConsentRepository extends JpaRepository<MemberConsent, UUID> {

    List<MemberConsent> findByMemberIdAndDeletedFalse(UUID memberId);

}
