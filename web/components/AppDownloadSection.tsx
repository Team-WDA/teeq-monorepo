import shared from "@/styles/shared.module.scss";
import styles from "./AppDownloadSection.module.scss";

export default function AppDownloadSection() {
  return (
    <section className={styles.section} id="download">
      <div className={shared.container}>
        <h2>말하고 싶은 순간, 티크</h2>
        <p className={styles.lead}>곧 앱 스토어에서 만날 수 있어요.</p>
        {/* 앱스토어 출시 후 QR 코드와 스토어 링크로 바꾼다 */}
        <div className={styles.stores}>
          <span>
            <small>출시 준비 중</small>App Store
          </span>
          <span>
            <small>출시 준비 중</small>Google Play
          </span>
        </div>
        <img src="/images/friends.webp" alt="" width={620} height={532} />
      </div>
    </section>
  );
}
