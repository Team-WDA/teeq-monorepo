import Link from "next/link";
import shared from "@/styles/shared.module.scss";
import styles from "./not-found.module.scss";

export default function NotFoundPage() {
  return (
    <section className={styles.notFound}>
      <div className={shared.container}>
        <h1>페이지를 찾을 수 없어요</h1>
        <p className={styles.lead}>주소가 바뀌었거나 삭제된 글이에요.</p>
        <p className={styles.homeLink}>
          <Link className={shared.primaryButton} href="/">
            홈으로 가기
          </Link>
        </p>
      </div>
    </section>
  );
}
