import shared from "@/styles/shared.module.scss";
import PhoneScreenshotFrame from "./PhoneScreenshotFrame";
import styles from "./ServiceIntroductionSection.module.scss";

export default function ServiceIntroductionSection() {
  return (
    <section className={styles.section} id="service">
      <div className={shared.container}>
        <div className={styles.row}>
          <div className={styles.screenshotBox}>
            <PhoneScreenshotFrame
              imageUrl="/images/screen-personality.webp"
              description="온보딩에서 친구의 성격을 고르는 화면"
              widthPercent={39}
              position={{ left: "6%", top: "11%" }}
            />
            <PhoneScreenshotFrame
              imageUrl="/images/screen-name.webp"
              description="완성된 캐릭터에게 이름을 지어 주는 화면"
              widthPercent={39}
              position={{ right: "6%", top: "24%" }}
            />
          </div>
          <div>
            <h2>성격도 말투도 내가 고른 친구</h2>
            <p>
              관계, 성격, 말투, 목소리까지 질문 일곱 개에 답하면 나와 맞는 캐릭터가 나타나요. 이름은 직접 지어 주고,
              마음이 바뀌면 언제든 다시 고를 수 있어요.
            </p>
          </div>
        </div>
        <div className={styles.row}>
          <div className={`${styles.screenshotBox} ${styles.limeBox}`}>
            <PhoneScreenshotFrame
              imageUrl="/images/screen-call.webp"
              description="캐릭터 티티와 통화 중인 화면"
              widthPercent={46}
              position={{ left: "27%", top: "10%" }}
            />
          </div>
          <div>
            <h2>쓰지 않고, 그냥 말하면 돼요</h2>
            <p>버튼을 누르면 전화가 걸려요. 상대가 말하는 중에 끼어들어도 되고, 할 말을 다 정하지 않고 걸어도 괜찮아요.</p>
          </div>
        </div>
        <div className={styles.row}>
          <div className={styles.screenshotBox}>
            <PhoneScreenshotFrame
              imageUrl="/images/screen-home.webp"
              description="어제 하던 과제는 잘 되어 가는지 먼저 물어보는 홈 화면"
              widthPercent={52}
              position={{ left: "24%", top: "10%" }}
            />
          </div>
          <div>
            <h2>어제 한 이야기를 먼저 물어봐요</h2>
            <p>
              내가 했던 이야기를 사소한 것까지 다 기억해 줘요. 오래 알고 지낸 친구처럼, 다음 통화에서 그 이야기를
              자연스럽게 이어 가요.
            </p>
          </div>
        </div>
      </div>
    </section>
  );
}
