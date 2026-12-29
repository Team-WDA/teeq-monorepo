package kr.co.teeq.api.member.core.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.Objects;
import kr.co.teeq.api.common.core.entity.BaseEntity;
import kr.co.teeq.api.member.core.constant.ConsentType;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * 회원의 필수 동의 이력. 새 문서 버전에 동의하면 기존 행을 바꾸지 않고 행을 추가한다.
 */
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
@Entity
@Table(name = "member_consent")
public class MemberConsent extends BaseEntity {

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "member_id", nullable = false)
    private Member member;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 50)
    private ConsentType consentType;

    // 동의한 문서의 버전. 문서가 없는 항목(만 14세 이상 확인)만 null이다
    @Column(length = 50)
    private String documentVersion;

    @Column(nullable = false)
    private Instant agreedAt;

    private MemberConsent(Member member, ConsentType consentType, String documentVersion, Instant agreedAt) {
        this.member = member;
        this.consentType = consentType;
        this.documentVersion = documentVersion;
        this.agreedAt = agreedAt;
    }

    public static MemberConsent of(Member member, ConsentType consentType, String documentVersion, Instant agreedAt) {
        return new MemberConsent(member, consentType, documentVersion, agreedAt);
    }

    public boolean isSameConsent(ConsentType consentType, String documentVersion) {
        return this.consentType == consentType && Objects.equals(this.documentVersion, documentVersion);
    }

}
