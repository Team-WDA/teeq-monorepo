import type { CSSProperties } from "react";
import shared from "@/styles/shared.module.scss";
import styles from "./HeroSection.module.scss";

// x, y, width: Figma 1920px 프레임 기준 좌표. CSS에서 화면 폭에 맞춰 비율로 변환한다
function framePosition(x: number, y: number, width: number): CSSProperties {
  return { "--x": x, "--y": y, "--w": width } as CSSProperties;
}

// duration, delay: 캐릭터가 위아래로 둥실거리는 주기와 시작 시점
const characters = [
  { name: "round", x: 106, y: 923, width: 325, duration: "3.1s", delay: "-1.2s" },
  { name: "triangle", x: 1437, y: 943, width: 298, duration: "3.6s", delay: "-.4s" },
  { name: "cloud", x: 265, y: 1062, width: 282, duration: "2.8s", delay: "-2s" },
  { name: "spiky", x: 493, y: 1058, width: 237, duration: "3.3s", delay: "-.9s" },
  { name: "bunny", x: 1239, y: 1057, width: 273, duration: "3.8s", delay: "-2.6s" },
];

export default function HeroSection() {
  return (
    <section className={styles.hero} id="top">
      <h1 className={shared.container}>
        말을 걸면, <br />
        나만의 관계가 시작된다
      </h1>
      <p className={`${shared.container} ${styles.lead}`}>내가 고른 AI 친구와 전화하듯 이야기하는 앱, 티크</p>
      <div className={styles.stage}>
        <svg className={styles.hills} viewBox="0 0 1920 276" preserveAspectRatio="none" aria-hidden>
          <path
            fill="#f7fde4"
            d="M481 0C680.066 0 864.649 52.458 1016.49 141.925C1151.29 58.858 1336.4 20 1545 20C1690 20 1822 58 1920 112V277H0V103C130 38 290 0 481 0Z"
          />
        </svg>
        <div className={styles.frame}>
          <img className={styles.orb} src="/images/orb.webp" alt="" style={framePosition(296, -60, 1400)} />
          <img
            className={styles.phones}
            src="/images/phones.webp"
            alt="티크 앱의 시작 화면과 통화 화면"
            style={framePosition(356, 40, 1280)}
            fetchPriority="high"
          />
          {characters.map(({ name, x, y, width, duration, delay }) => (
            <img
              key={name}
              className={`${styles.character} ${styles[name]}`}
              src={`/images/char-${name}.webp`}
              alt=""
              style={{ ...framePosition(x, y, width), animationDuration: duration, animationDelay: delay }}
            />
          ))}
        </div>
      </div>
    </section>
  );
}
