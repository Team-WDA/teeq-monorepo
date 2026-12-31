package kr.co.teeq.api.blog.core.constant;

/**
 * 블로그 글의 공개 상태. 한 번 발행한 글은 임시저장으로 되돌리지 않고 비공개로만 내린다.
 */
public enum BlogPostStatus {
    DRAFT("임시저장"),
    PUBLISHED("발행"),
    PRIVATE("비공개");

    private final String label;

    BlogPostStatus(String label) {
        this.label = label;
    }

    public String label() {
        return label;
    }

    public boolean canTransitionTo(BlogPostStatus target) {
        return switch (this) {
            case DRAFT, PRIVATE -> target == PUBLISHED;
            case PUBLISHED -> target == PRIVATE;
        };
    }

}
