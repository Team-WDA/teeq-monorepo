package kr.co.teeq.api.call.application.service;

import java.util.Optional;
import java.util.Set;
import kr.co.teeq.api.call.application.dto.response.FeedbackTargetCall;
import kr.co.teeq.api.call.application.dto.response.LatestFeedbackableCall;
import kr.co.teeq.api.call.core.constant.CallStatus;
import kr.co.teeq.api.call.core.entity.CallHistory;
import kr.co.teeq.api.call.core.repository.CallHistoryRepository;
import kr.co.teeq.api.common.core.exception.CustomException;
import kr.co.teeq.api.common.core.exception.ErrorCode;
import kr.co.teeq.api.member.core.entity.Member;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Limit;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 피드백 도메인이 사용하는 대상 통화 조회. 상태를 바꾸지 않으므로 잠금 없이 읽기 전용으로 조회한다.
 */
@Service
@RequiredArgsConstructor
public class CallFeedbackTargetService {

    // 통화 순번에서 제외하는 상태
    private static final Set<CallStatus> CALL_INDEX_EXCLUDED_STATUSES = Set.of(CallStatus.FAILED, CallStatus.CANCELLED);

    private final CallHistoryRepository callHistoryRepository;

    // 본인 통화가 아니거나 없으면 존재 여부를 숨기려고 같은 404로 응답한다
    @Transactional(readOnly = true)
    public FeedbackTargetCall getFeedbackTarget(Member member, String callSessionId) {
        CallHistory callHistory = callHistoryRepository.findByCallSessionIdAndDeletedFalse(callSessionId)
            .filter(found -> found.getMember().getId().equals(member.getId()))
            .orElseThrow(() -> new CustomException(ErrorCode.CALL_SESSION_NOT_FOUND));
        if (!callHistory.isFeedbackable()) {
            throw new CustomException(ErrorCode.CALL_NOT_FEEDBACKABLE);
        }
        return new FeedbackTargetCall(callHistory, countCallIndex(member, callHistory));
    }

    // 피드백 가능한(통화 시간이 1초 이상인 종료, 만료) 통화 중 가장 최근 것. 없으면 empty
    @Transactional(readOnly = true)
    public Optional<LatestFeedbackableCall> findLatestFeedbackableCall(Member member) {
        return callHistoryRepository
            .findLatestFeedbackableCall(member.getId(), CallStatus.ENDED, CallStatus.EXPIRED, Limit.of(1))
            .map(callHistory -> new LatestFeedbackableCall(
                callHistory.getId(), callHistory.getCallSessionId(), countCallIndex(member, callHistory)));
    }

    // 피드백 대상이 될 만한 이전 통화가 있는지
    @Transactional(readOnly = true)
    public boolean hasFeedbackableCall(Member member) {
        return callHistoryRepository.existsFeedbackableCall(member.getId(), CallStatus.ENDED, CallStatus.EXPIRED);
    }

    private int countCallIndex(Member member, CallHistory callHistory) {
        long callIndex = callHistoryRepository.countCallIndex(
            member.getId(), CALL_INDEX_EXCLUDED_STATUSES, CallStatus.ENDED, callHistory.getStartedAt());
        return Math.toIntExact(callIndex);
    }

}
