import type { Metadata } from "next";
import BlogPostList from "@/components/BlogPostList";
import { getBlogPosts } from "@/lib/blogPosts";
import shared from "@/styles/shared.module.scss";
import styles from "./page.module.scss";

export const revalidate = 60;

const DESCRIPTION = "티크를 만들며 고민하고, 부딪히고, 고쳐 온 이야기를 기록해요.";

export const metadata: Metadata = { title: "Behind TeeQ", description: DESCRIPTION };

export default async function BlogPostListPage() {
  const blogPosts = await getBlogPosts();
  return (
    <section className={styles.blogPostListPage}>
      <div className={shared.container}>
        <h1 lang="en">Behind TeeQ</h1>
        <p className={styles.lead}>{DESCRIPTION}</p>
        <BlogPostList blogPosts={blogPosts} />
      </div>
    </section>
  );
}
