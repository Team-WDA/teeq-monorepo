package kr.co.teeq.api.member.application.controller;

import com.chuseok22.logging.annotation.LogMonitoring;
import jakarta.validation.Valid;
import kr.co.teeq.api.member.application.dto.request.MemberConsentRecordRequest;
import kr.co.teeq.api.member.application.dto.response.MemberConsentStatusResponse;
import kr.co.teeq.api.member.application.service.MemberConsentService;
import kr.co.teeq.api.member.core.principal.AuthenticatedMember;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/members/me/consents")
@RequiredArgsConstructor
public class MemberConsentController implements MemberConsentControllerDocs {

    private final MemberConsentService memberConsentService;

    @LogMonitoring
    @GetMapping
    public ResponseEntity<MemberConsentStatusResponse> getConsentStatus(
        @AuthenticationPrincipal AuthenticatedMember authenticatedMember) {
        return ResponseEntity.ok(memberConsentService.getStatus(authenticatedMember.member()));
    }

    @LogMonitoring
    @PostMapping
    public ResponseEntity<MemberConsentStatusResponse> recordConsents(
        @AuthenticationPrincipal AuthenticatedMember authenticatedMember,
        @Valid @RequestBody MemberConsentRecordRequest request) {
        return ResponseEntity.ok(memberConsentService.record(authenticatedMember.member(), request.consents()));
    }

}
