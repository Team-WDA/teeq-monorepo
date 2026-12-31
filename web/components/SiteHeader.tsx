"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useState } from "react";
import shared from "@/styles/shared.module.scss";
import styles from "./SiteHeader.module.scss";
import TeeqLogo from "./TeeqLogo";

const SERVICE_HASH = "#service";

export default function SiteHeader() {
  const pathname = usePathname();
  const [isMenuOpen, setIsMenuOpen] = useState(false);
  const [hash, setHash] = useState("");
  const isBlogPage = pathname.startsWith("/blog");

  // Next.js 링크로 #service 같은 해시 이동을 하면 hashchange가 생기지 않아 클릭 뒤에 직접 읽는다
  useEffect(() => {
    const readHash = () => setHash(window.location.hash);
    const handleClick = (event: MouseEvent) => {
      const anchor = (event.target as HTMLElement).closest("a");
      if (anchor?.href) setHash(new URL(anchor.href).hash);
    };
    readHash();
    document.addEventListener("click", handleClick, true);
    window.addEventListener("hashchange", readHash);
    window.addEventListener("popstate", readHash);
    return () => {
      document.removeEventListener("click", handleClick, true);
      window.removeEventListener("hashchange", readHash);
      window.removeEventListener("popstate", readHash);
    };
  }, []);

  useEffect(() => {
    setIsMenuOpen(false);
    setHash(window.location.hash);
  }, [pathname]);

  const currentPage = (isCurrent: boolean) => (isCurrent ? ("page" as const) : undefined);

  return (
    <header className={styles.header}>
      <nav className={`${shared.container} ${styles.navigation}`} aria-label="주 메뉴">
        <Link
          className={styles.logo}
          href="/"
          aria-label="TeeQ 홈"
          onClick={() => {
            if (pathname === "/") window.scrollTo(0, 0);
          }}
        >
          <TeeqLogo />
        </Link>
        <div
          className={isMenuOpen ? `${styles.menu} ${styles.menuOpen}` : styles.menu}
          id="menu"
          onClick={() => setIsMenuOpen(false)}
        >
          <Link href={`/${SERVICE_HASH}`} aria-current={currentPage(!isBlogPage && hash === SERVICE_HASH)}>
            서비스
          </Link>
          <Link href="/blog" aria-current={currentPage(isBlogPage)}>
            Behind TeeQ
          </Link>
        </div>
        <Link className={`${shared.primaryButton} ${styles.downloadLink}`} href="/#download">
          앱 다운로드
        </Link>
        <button
          className={styles.menuButton}
          aria-label="메뉴"
          aria-expanded={isMenuOpen}
          aria-controls="menu"
          onClick={() => setIsMenuOpen((previous) => !previous)}
        >
          <span>
            <i />
            <i />
          </span>
        </button>
      </nav>
    </header>
  );
}
