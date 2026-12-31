import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { cache } from "react";
import AdjacentBlogPostNavigation from "@/components/AdjacentBlogPostNavigation";
import BlogPostBody from "@/components/BlogPostBody";
import BlogPostCover from "@/components/BlogPostCover";
import { BLOG_POST_CATEGORY_LABELS, formatPublishedDate } from "@/lib/blogPost";
import { getBlogPost, getBlogPosts } from "@/lib/blogPosts";
import { highlightCodeBlocks } from "@/lib/highlightCodeBlocks";
import shared from "@/styles/shared.module.scss";
import styles from "./page.module.scss";

type Props = { params: Promise<{ slug: string }> };

export const revalidate = 60;

const findBlogPost = cache(getBlogPost);

// 빌드할 때는 만들지 않고 처음 열릴 때 만들어 캐시한다
export function generateStaticParams() {
  return [];
}

// 글마다 공유 미리보기(카카오톡·검색)에 제목, 요약, 표지가 보이게 한다
export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const blogPost = await findBlogPost((await params).slug);
  if (!blogPost) return {};
  return {
    title: `${blogPost.title} | TeeQ`,
    description: blogPost.summary,
    openGraph: {
      type: "article",
      siteName: "TeeQ",
      locale: "ko_KR",
      url: `/blog/${blogPost.slug}`,
      title: blogPost.title,
      description: blogPost.summary,
      images: [blogPost.coverImageUrl],
    },
  };
}

export default async function BlogPostDetailPage({ params }: Props) {
  const { slug } = await params;
  const blogPost = await findBlogPost(slug);
  if (!blogPost) notFound();

  const blogPosts = await getBlogPosts();
  const index = blogPosts.findIndex((candidate) => candidate.slug === slug);
  const newerBlogPost = index > 0 ? blogPosts[index - 1] : undefined;
  const olderBlogPost = index >= 0 ? blogPosts[index + 1] : undefined;

  return (
    <article className={styles.article}>
      <div className={styles.articleContainer}>
        <Link className={shared.textLink} href="/blog">
          글 목록
        </Link>
        <h1>{blogPost.title}</h1>
        <p className={styles.meta}>
          {BLOG_POST_CATEGORY_LABELS[blogPost.category]} · {formatPublishedDate(blogPost.publishedDate)} ·{" "}
          {blogPost.authorName}
        </p>
        <div className={styles.cover}>
          <BlogPostCover blogPost={blogPost} aspectRatio="16 / 8" />
        </div>
        <BlogPostBody html={highlightCodeBlocks(blogPost.body)} />
        <AdjacentBlogPostNavigation olderBlogPost={olderBlogPost} newerBlogPost={newerBlogPost} />
      </div>
    </article>
  );
}
