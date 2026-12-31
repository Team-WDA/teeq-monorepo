package kr.co.teeq.api.blog.core.constant;

/**
 * 블로그 글 카테고리. 소개 사이트(web)의 카테고리 필터와 같은 값이다.
 */
public enum BlogPostCategory {
    AI("AI"),
    PLANNING_DESIGN("기획/디자인"),
    DEVELOPMENT("개발"),
    DATA("데이터");

    private final String label;

    BlogPostCategory(String label) {
        this.label = label;
    }

    public String label() {
        return label;
    }

}
