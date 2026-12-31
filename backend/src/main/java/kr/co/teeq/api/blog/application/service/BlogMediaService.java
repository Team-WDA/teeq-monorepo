package kr.co.teeq.api.blog.application.service;

import kr.co.teeq.api.blog.application.dto.response.BlogMediaUploadResponse;
import kr.co.teeq.api.media.application.service.MediaService;
import kr.co.teeq.api.media.core.constant.MediaCategory;
import kr.co.teeq.api.media.core.model.StoredMedia;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

/**
 * 블로그 표지와 본문에 쓰는 이미지·동영상 업로드.
 */
@Service
@RequiredArgsConstructor
public class BlogMediaService {

    private final MediaService mediaService;

    public BlogMediaUploadResponse uploadImage(MultipartFile file) {
        return toResponse(MediaCategory.BLOG_IMAGE, mediaService.storeImage(MediaCategory.BLOG_IMAGE, file));
    }

    public BlogMediaUploadResponse uploadVideo(MultipartFile file) {
        return toResponse(MediaCategory.BLOG_VIDEO, mediaService.storeVideo(MediaCategory.BLOG_VIDEO, file));
    }

    private BlogMediaUploadResponse toResponse(MediaCategory category, StoredMedia storedMedia) {
        return new BlogMediaUploadResponse(storedMedia.key(), mediaService.urlFor(category, storedMedia.key()));
    }

}
