"use client";

import { useRouter } from "next/navigation";
import type { MouseEvent } from "react";
import styles from "./BlogPostBody.module.scss";

export default function BlogPostBody({ html }: { html: string }) {
  const router = useRouter();

  // 본문 안의 사이트 내부 링크(/blog/...)는 새로고침 없이 이동한다
  const navigateInternalLink = (event: MouseEvent<HTMLDivElement>) => {
    const anchor = (event.target as HTMLElement).closest("a");
    const href = anchor?.getAttribute("href");
    if (!href?.startsWith("/") || event.metaKey || event.ctrlKey || event.shiftKey) return;
    event.preventDefault();
    router.push(href);
  };

  return <div className={styles.body} onClick={navigateInternalLink} dangerouslySetInnerHTML={{ __html: html }} />;
}
