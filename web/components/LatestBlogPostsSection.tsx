import Link from "next/link";
import { BLOG_POST_CATEGORY_LABELS, formatPublishedDate, type BlogPostSummary } from "@/lib/blogPost";
import shared from "@/styles/shared.module.scss";
import BlogPostCover from "./BlogPostCover";
import styles from "./LatestBlogPostsSection.module.scss";

export default function LatestBlogPostsSection({ blogPosts }: { blogPosts: BlogPostSummary[] }) {
  return (
    <section className={styles.section}>
      <div className={shared.container}>
        <header>
          <h2 lang="en">Behind TeeQ</h2>
          <Link className={shared.textLink} href="/blog">
            전체 보기
          </Link>
        </header>
        <div className={styles.cards}>
          {blogPosts.map((blogPost) => (
            <Link className={styles.card} href={`/blog/${blogPost.slug}`} key={blogPost.slug}>
              <BlogPostCover blogPost={blogPost} />
              <h3>{blogPost.title}</h3>
              <span className={styles.meta}>
                {BLOG_POST_CATEGORY_LABELS[blogPost.category]} · {formatPublishedDate(blogPost.publishedDate)}
              </span>
            </Link>
          ))}
        </div>
      </div>
    </section>
  );
}
