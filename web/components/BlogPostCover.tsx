import type { BlogPostSummary } from "@/lib/blogPost";
import styles from "./BlogPostCover.module.scss";

type Props = {
  blogPost: Pick<BlogPostSummary, "coverImageUrl" | "coverBackgroundColor">;
  aspectRatio?: string;
};

export default function BlogPostCover({ blogPost, aspectRatio = "4 / 3" }: Props) {
  return (
    <div className={styles.cover} style={{ background: blogPost.coverBackgroundColor, aspectRatio }}>
      <img src={blogPost.coverImageUrl} alt="" loading="lazy" />
    </div>
  );
}
