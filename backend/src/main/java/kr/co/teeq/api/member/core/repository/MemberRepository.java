package kr.co.teeq.api.member.core.repository;

import jakarta.persistence.LockModeType;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import kr.co.teeq.api.member.core.entity.Member;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Lock;

public interface MemberRepository extends JpaRepository<Member, UUID>, JpaSpecificationExecutor<Member> {

    Optional<Member> findByIdAndDeletedFalse(UUID id);

    // 같은 회원의 동시 동의 저장을 직렬화하기 위해 행을 잠그고 조회한다
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<Member> findWithLockByIdAndDeletedFalse(UUID id);

    Optional<Member> findByFirebaseUidAndDeletedFalse(String firebaseUid);

    Optional<Member> findByNicknameIgnoreCaseAndDeletedFalse(String nickname);

    // 활성(deleted = false)이고 내부 계정이 아닌 회원 수(관리자 홈의 총 회원, 온보딩 완료율 분모)
    long countByDeletedFalseAndInternalFalse();

    // 생성 시각이 createdAtFrom 이상인 활성(deleted = false) 비내부 회원 수(관리자 홈의 오늘 가입)
    long countByCreatedAtGreaterThanEqualAndDeletedFalseAndInternalFalse(Instant createdAtFrom);

    // 활성(deleted = false) 내부 계정 수(관리자 홈의 "내부 N명 제외")
    long countByDeletedFalseAndInternalTrue();

    // 생성 시각 내림차순 최근 활성(deleted = false) 회원 5명(관리자 홈의 최근 가입)
    List<Member> findTop5ByDeletedFalseOrderByCreatedAtDesc();

}
