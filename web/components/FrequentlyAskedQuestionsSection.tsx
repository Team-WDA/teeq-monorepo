import shared from "@/styles/shared.module.scss";
import styles from "./FrequentlyAskedQuestionsSection.module.scss";

const questionsAndAnswers = [
  ["전화를 받는 건 사람인가요?", "아니요. 티크의 캐릭터는 모두 AI예요. 사람이 통화에 참여하지 않아요."],
  ["하루에 얼마나 통화할 수 있나요?", "지금은 하루 3분까지 무료로 통화할 수 있어요. 한도는 다음 날 다시 채워져요."],
  ["캐릭터를 바꿀 수 있나요?", "네. 홈의 ‘캐릭터 수정’에서 성격과 말투, 목소리를 다시 고를 수 있어요."],
  ["몇 살부터 쓸 수 있나요?", "만 14세 이상이면 가입할 수 있어요."],
  [
    "힘든 이야기를 해도 되나요?",
    "네, 편하게 이야기해도 돼요. 다만 티크는 전문 상담이나 치료를 대신하지 않아요. 지금 많이 힘들다면 자살예방 상담전화 109에 24시간 연락할 수 있어요.",
  ],
];

export default function FrequentlyAskedQuestionsSection() {
  return (
    <section className={styles.section} id="faq">
      <div className={`${shared.container} ${styles.content}`}>
        <h2>자주 묻는 질문</h2>
        <div>
          {questionsAndAnswers.map(([question, answer], index) => (
            <details key={question} open={index === 0}>
              <summary>{question}</summary>
              <p>{answer}</p>
            </details>
          ))}
        </div>
      </div>
    </section>
  );
}
