import { PHASE_PRODUCTION_BUILD } from "next/constants";
import type { BlogPost, BlogPostSummary } from "./blogPost";

const API_BASE_URL = process.env.API_BASE_URL ?? "https://api.teeq.co.kr";
const REVALIDATE_SECONDS = 60;

// 이미지를 만드는 시점에는 API에 의존하지 않는다. 글은 실행 후 ISR로 채워진다
const isBuildPhase = process.env.NEXT_PHASE === PHASE_PRODUCTION_BUILD;

function requestApi(path: string): Promise<Response> {
  return fetch(`${API_BASE_URL}${path}`, { next: { revalidate: REVALIDATE_SECONDS } });
}

// 실패하면 예외를 던진다. ISR 갱신 중이면 Next.js가 이전 화면을 그대로 유지한다
function assertSuccess(response: Response): void {
  if (!response.ok) {
    throw new Error(`블로그 API 응답 오류: ${response.status} ${response.url}`);
  }
}

// 발행된 글만 최신순으로 온다
export async function getBlogPosts(): Promise<BlogPostSummary[]> {
  if (isBuildPhase) return [];
  const response = await requestApi("/api/blog-posts");
  assertSuccess(response);
  const { items } = (await response.json()) as { items: BlogPostSummary[] };
  return items;
}

export async function getBlogPost(slug: string): Promise<BlogPost | null> {
  const response = await requestApi(`/api/blog-posts/${encodeURIComponent(slug)}`);
  if (response.status === 404) return null;
  assertSuccess(response);
  return (await response.json()) as BlogPost;
}
