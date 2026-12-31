import shared from "@/styles/shared.module.scss";
import styles from "./SiteFooter.module.scss";

const CONTACT_EMAIL = "wda266222@gmail.com";

export default function SiteFooter() {
  return (
    <footer className={styles.footer}>
      <div className={`${shared.container} ${styles.content}`}>
        <p>© 2026 WDA</p>
        <p>
          협업과 투자 문의 <a href={`mailto:${CONTACT_EMAIL}`}>{CONTACT_EMAIL}</a>
        </p>
      </div>
    </footer>
  );
}
