// 필드 이름은 BE 응답(BlogPostSummaryResponse, BlogPostDetailResponse)과 같다
export type BlogPostCategory = "AI" | "PLANNING_DESIGN" | "DEVELOPMENT" | "DATA";

export type BlogPostSummary = {
  slug: string;
  title: string;
  summary: string;
  category: BlogPostCategory;
  coverImageUrl: string;
  coverBackgroundColor: string;
  authorName: string;
  publishedDate: string; // YYYY-MM-DD
};

export type BlogPost = BlogPostSummary & {
  body: string; // 어드민 에디터가 만든 HTML
};

export const BLOG_POST_CATEGORY_LABELS: Record<BlogPostCategory, string> = {
  AI: "AI",
  PLANNING_DESIGN: "기획/디자인",
  DEVELOPMENT: "개발",
  DATA: "데이터",
};

export function formatPublishedDate(publishedDate: string): string {
  const [year, month, day] = publishedDate.split("-").map(Number);
  return `${year}. ${month}. ${day}.`;
}
