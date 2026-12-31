package kr.co.teeq.api.blog.core.repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;
import kr.co.teeq.api.blog.core.constant.BlogPostStatus;
import kr.co.teeq.api.blog.core.entity.BlogPost;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface BlogPostRepository extends JpaRepository<BlogPost, UUID> {

    Optional<BlogPost> findByIdAndDeletedFalse(UUID id);

    Optional<BlogPost> findBySlugAndStatusAndDeletedFalse(String slug, BlogPostStatus status);

    List<BlogPost> findAllByStatusAndDeletedFalseOrderByPublishedDateDescCreatedAtDesc(BlogPostStatus status);

    Page<BlogPost> findAllByDeletedFalse(Pageable pageable);

    Page<BlogPost> findAllByStatusAndDeletedFalse(BlogPostStatus status, Pageable pageable);

}
