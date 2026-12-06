package kr.co.teeq.api.admin.application.controller;

import com.chuseok22.logging.annotation.LogMonitoring;
import io.swagger.v3.oas.annotations.Hidden;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import kr.co.teeq.api.admin.application.dto.response.AdminLogDownloadResponse;
import kr.co.teeq.api.admin.application.dto.response.AdminLogPageResponse;
import kr.co.teeq.api.admin.application.service.AdminLogService;
import kr.co.teeq.api.admin.application.view.AdminTabs;
import kr.co.teeq.api.log.core.constant.LogSource;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.InputStreamResource;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.util.UriComponentsBuilder;

/**
 * 로그 화면. 서버 종류(BE/AI)별 일자 파일 목록, 줄 단위 열람, 원본 다운로드를 보여 준다.
 * 잘못된 source·date 값은 오류 화면(400), 없는 일자는 오류 화면(404)으로 보인다.
 */
@Hidden
@Controller
@RequiredArgsConstructor
@RequestMapping("/admin/logs")
public class AdminLogController {

    private static final String LOG_LIST_VIEW = "admin/logs";
    private static final String LOG_VIEW = "admin/log-view";
    private static final String LOGS_PATH = "/admin/logs";
    private static final String LOG_VIEW_PATH = "/admin/logs/view";
    private static final String LOG_DOWNLOAD_PATH = "/admin/logs/download";
    private static final MediaType PLAIN_TEXT_UTF8 = new MediaType(MediaType.TEXT_PLAIN, StandardCharsets.UTF_8);
    private static final MediaType GZIP = MediaType.parseMediaType("application/gzip");

    private final AdminLogService adminLogService;

    @LogMonitoring
    @GetMapping
    public String list(@RequestParam(defaultValue = "BACKEND") LogSource source, Model model) {
        model.addAttribute("logList", adminLogService.getFileList(source));
        addTabs(model, source);
        return LOG_LIST_VIEW;
    }

    @LogMonitoring
    @GetMapping("/view")
    public String view(
        @RequestParam(defaultValue = "BACKEND") LogSource source,
        @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date,
        @RequestParam(defaultValue = "0") int page,
        Model model) {
        AdminLogPageResponse logPage = adminLogService.getPage(source, date, page);
        model.addAttribute("logPage", logPage);
        model.addAttribute("currentPageNumber", logPage.pageNumber() + 1);
        // 페이지 0이 가장 최신 줄이므로 다음 번호가 더 오래된 줄, 이전 번호가 더 최신 줄이다
        model.addAttribute("olderPageUrl",
            logPage.pageNumber() + 1 < logPage.totalPages() ? viewUrl(source, date, logPage.pageNumber() + 1) : null);
        model.addAttribute("newerPageUrl",
            logPage.pageNumber() > 0 ? viewUrl(source, date, logPage.pageNumber() - 1) : null);
        model.addAttribute("downloadUrl",
            sourceDateUrl(LOG_DOWNLOAD_PATH, source, date).build().encode().toUriString());
        model.addAttribute("listUrl", UriComponentsBuilder.fromPath(LOGS_PATH)
            .queryParam("source", source.name()).build().encode().toUriString());
        addTabs(model, source);
        return LOG_VIEW;
    }

    // 로그 본문을 응답으로 흘려 보내므로 로깅 aspect가 응답 본문(InputStreamResource)을 직렬화하며 소비하지 않도록 끈다
    @LogMonitoring(logResult = false)
    @GetMapping("/download")
    public ResponseEntity<InputStreamResource> download(
        @RequestParam(defaultValue = "BACKEND") LogSource source,
        @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date) {
        AdminLogDownloadResponse download = adminLogService.getDownload(source, date);
        ResponseEntity.BodyBuilder response = ResponseEntity.ok()
            .header(HttpHeaders.CONTENT_DISPOSITION,
                ContentDisposition.attachment().filename(download.fileName()).build().toString())
            .contentType(download.compressed() ? GZIP : PLAIN_TEXT_UTF8);
        // 쓰는 중인 .log는 조회 시점과 전송 시점의 크기가 달라질 수 있어 압축 파일일 때만 길이를 알린다
        if (download.compressed()) {
            response.contentLength(download.sizeBytes());
        }
        return response.body(new InputStreamResource(download.content()));
    }

    private void addTabs(Model model, LogSource source) {
        model.addAttribute("logTabs", AdminTabs.logs());
        model.addAttribute("activeLogTabKey", source.directoryName());
    }

    private String viewUrl(LogSource source, LocalDate date, int page) {
        return sourceDateUrl(LOG_VIEW_PATH, source, date).queryParam("page", page).build().encode().toUriString();
    }

    private UriComponentsBuilder sourceDateUrl(String path, LogSource source, LocalDate date) {
        return UriComponentsBuilder.fromPath(path).queryParam("source", source.name()).queryParam("date", date);
    }

}
