package kr.co.teeq.api.member.core.constant;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/**
 * 서비스를 이용하려면 모두 동의해야 하는 항목. 문서가 있는 항목은 동의한 문서 버전을 함께 기록한다.
 */
@Getter
@RequiredArgsConstructor
public enum ConsentType {

    SERVICE_TERMS(true),
    PRIVACY_POLICY(true),
    AGE_OVER_FOURTEEN(false),
    EXTERNAL_AI_TRANSFER(true);

    private final boolean documentRequired;

}
