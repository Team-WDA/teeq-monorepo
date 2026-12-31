package kr.co.teeq.api.blog.application.dto.response;

// key는 표지 이미지를 저장할 때, url은 본문에 넣을 때 쓴다
public record BlogMediaUploadResponse(String key, String url) {

}
