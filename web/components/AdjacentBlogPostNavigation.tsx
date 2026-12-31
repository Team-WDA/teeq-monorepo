import Link from "next/link";
import type { BlogPostSummary } from "@/lib/blogPost";
import styles from "./AdjacentBlogPostNavigation.module.scss";

type Props = {
  olderBlogPost?: BlogPostSummary;
  newerBlogPost?: BlogPostSummary;
};

export default function AdjacentBlogPostNavigation({ olderBlogPost, newerBlogPost }: Props) {
  if (!olderBlogPost && !newerBlogPost) return null;

  return (
    <nav className={styles.navigation} aria-label="다른 글">
      {olderBlogPost ? (
        <Link href={`/blog/${olderBlogPost.slug}`}>
          <small>이전 글</small>
          {olderBlogPost.title}
        </Link>
      ) : (
        <span />
      )}
      {newerBlogPost && (
        <Link className={styles.newer} href={`/blog/${newerBlogPost.slug}`}>
          <small>다음 글</small>
          {newerBlogPost.title}
        </Link>
      )}
    </nav>
  );
}
