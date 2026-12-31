"use client";

import Link from "next/link";
import { useState } from "react";
import {
  BLOG_POST_CATEGORY_LABELS,
  formatPublishedDate,
  type BlogPostCategory,
  type BlogPostSummary,
} from "@/lib/blogPost";
import BlogPostCover from "./BlogPostCover";
import styles from "./BlogPostList.module.scss";

type CategoryFilter = BlogPostCategory | "ALL";

// 글이 없는 카테고리도 보인다
const CATEGORY_FILTERS: [CategoryFilter, string][] = [
  ["ALL", "전체"],
  ...(Object.entries(BLOG_POST_CATEGORY_LABELS) as [BlogPostCategory, string][]),
];

// 다른 페이지에 갔다 와도 고른 카테고리를 유지한다
let lastSelectedCategory: CategoryFilter = "ALL";

function groupByMonth(blogPosts: BlogPostSummary[]): [string, BlogPostSummary[]][] {
  const groups = new Map<string, BlogPostSummary[]>();
  for (const blogPost of blogPosts) {
    const month = blogPost.publishedDate.slice(0, 7);
    groups.set(month, [...(groups.get(month) ?? []), blogPost]);
  }
  return [...groups];
}

export default function BlogPostList({ blogPosts }: { blogPosts: BlogPostSummary[] }) {
  const [selectedCategory, setSelectedCategory] = useState(lastSelectedCategory);
  const selectCategory = (category: CategoryFilter) => {
    lastSelectedCategory = category;
    setSelectedCategory(category);
  };
  const visibleBlogPosts = blogPosts.filter(
    (blogPost) => selectedCategory === "ALL" || blogPost.category === selectedCategory,
  );

  return (
    <>
      <div className={styles.categoryFilters} role="group" aria-label="글 종류">
        {CATEGORY_FILTERS.map(([category, label]) => (
          <button
            key={category}
            aria-pressed={category === selectedCategory}
            onClick={() => selectCategory(category)}
          >
            {label}
          </button>
        ))}
      </div>
      {groupByMonth(visibleBlogPosts).map(([month, monthlyBlogPosts]) => {
        const [year, monthNumber] = month.split("-").map(Number);
        return (
          <section className={styles.month} key={month}>
            <h2>
              {year}년 {monthNumber}월
            </h2>
            <div>
              {monthlyBlogPosts.map((blogPost) => (
                <Link className={styles.blogPost} href={`/blog/${blogPost.slug}`} key={blogPost.slug}>
                  <div>
                    <h3>{blogPost.title}</h3>
                    <p>{blogPost.summary}</p>
                    <div className={styles.meta}>
                      {BLOG_POST_CATEGORY_LABELS[blogPost.category]} · {formatPublishedDate(blogPost.publishedDate)}
                    </div>
                  </div>
                  <div className={styles.cover}>
                    <BlogPostCover blogPost={blogPost} />
                  </div>
                </Link>
              ))}
            </div>
          </section>
        );
      })}
      {visibleBlogPosts.length === 0 && <p className={styles.empty}>아직 올라온 글이 없어요.</p>}
    </>
  );
}
