"use client";

import { useState, type CSSProperties, type KeyboardEvent } from "react";
import shared from "@/styles/shared.module.scss";
import styles from "./CallModesSection.module.scss";

type Line = ["character" | "user", string];
type Scene = { time: string; characterImage: string; lines: Line[] };
type CallMode = { name: string; background: string; text: string; cord: string; scenes: Scene[] };

// characterImage: public/images/mode-{characterImage}.webp (캐릭터 번호-표정). 몸통 크기를 맞춰 둔 이미지다
const callModes: CallMode[] = [
  {
    name: "평소처럼 수다", background: "#e7ffa3", text: "#1a1a1a", cord: "#c9f04f",
    scenes: [
      { time: "00:03", characterImage: "2-curious", lines: [["character", "왔어? 근데 목소리 왜 그래"], ["user", "나 팀장님 욕을 팀장님한테 보냈어"]] },
      { time: "01:20", characterImage: "2-excited", lines: [["character", "미쳤다. 읽었어?"], ["user", "읽었어. 답장이 ‘ㅎㅎ’야"]] },
      { time: "02:51", characterImage: "2-worried", lines: [["character", "‘ㅎㅎ’가 제일 무서운 건데"], ["user", "나 내일 연차 쓸까"]] },
    ],
  },
  {
    name: "고민 털어놓기", background: "#d3efc2", text: "#1a1a1a", cord: "#a9d990",
    scenes: [
      { time: "00:03", characterImage: "4-welcome", lines: [["character", "오늘 하루 어땠어?"], ["user", "새벽 2시에 전남친한테 ‘자니?’ 왔어"]] },
      { time: "01:34", characterImage: "4-worried", lines: [["user", "근데 나 벌써 ‘아니’라고 보냈어"], ["character", "아… 손이 너무 빨랐다"]] },
      { time: "02:55", characterImage: "4-curious", lines: [["character", "그래서 보고 싶은 거야, 심심한 거야?"], ["user", "…심심한 거네. 차단하러 간다"]] },
    ],
  },
  {
    name: "게임 한판", background: "#1b8440", text: "#ffffff", cord: "#38a45f",
    scenes: [
      { time: "00:03", characterImage: "5-excited", lines: [["character", "우리 게임 할까?"], ["user", "좋아, 밸런스 게임!"]] },
      { time: "01:12", characterImage: "5-curious", lines: [["character", "평생 여름이랑 평생 겨울 중에?"], ["user", "겨울. 붕어빵이 있잖아"]] },
      { time: "02:47", characterImage: "5-celebrate", lines: [["character", "아, 그건 못 이기지"], ["user", "다음엔 스무고개 하자"]] },
    ],
  },
  {
    name: "무서운 이야기", background: "#0d3f1f", text: "#ffffff", cord: "#1d5f34",
    scenes: [
      { time: "00:03", characterImage: "3-curious", lines: [["character", "무서운 이야기 하나 해 줄까?"], ["user", "응, 불 끄고 들을래"]] },
      { time: "01:26", characterImage: "3-worried", lines: [["character", "빈방에서 전화벨이 울렸는데…"], ["user", "잠깐, 그만! 불 켜고 올게"]] },
      { time: "02:50", characterImage: "3-welcome", lines: [["character", "괜찮아? 딴 얘기 할까?"], ["user", "응, 웃긴 걸로"]] },
    ],
  },
];

const CORD_PATH =
  "M-20 260C80 120 130 120 210 200C290 280 350 330 410 260C460 200 420 120 380 150C340 180 380 290 460 280C540 270 560 160 620 180C700 210 730 330 800 260C850 200 810 120 770 150C730 180 770 290 850 280C940 270 960 140 1030 170C1100 200 1140 260 1220 170";

const LIGHT_TEXT = "#ffffff";

export default function CallModesSection() {
  const [selectedIndex, setSelectedIndex] = useState(0);
  const callMode = callModes[selectedIndex];
  const isDark = callMode.text === LIGHT_TEXT;
  const panelStyle = {
    "--panel-background": callMode.background,
    "--panel-text": callMode.text,
    "--cord": callMode.cord,
    "--user-line-background": isDark ? "#bbff00" : "#1a1a1a",
    "--user-line-text": isDark ? "#1a1a1a" : "#fff",
  } as CSSProperties;

  const moveWithArrowKeys = (event: KeyboardEvent) => {
    const step = { ArrowRight: 1, ArrowLeft: -1 }[event.key];
    if (!step) return;
    event.preventDefault();
    const nextIndex = (selectedIndex + step + callModes.length) % callModes.length;
    setSelectedIndex(nextIndex);
    document.getElementById(`tab-${nextIndex}`)?.focus({ preventScroll: true });
  };

  return (
    <section className={styles.section} id="modes">
      <div className={shared.container}>
        <h2>오늘은 또 무슨 일로 전화했어?</h2>
        <div className={styles.tabs} role="tablist" aria-label="통화 종류" onKeyDown={moveWithArrowKeys}>
          {callModes.map((candidate, index) => (
            <button
              key={candidate.name}
              role="tab"
              id={`tab-${index}`}
              aria-controls="call"
              aria-selected={index === selectedIndex}
              tabIndex={index === selectedIndex ? 0 : -1}
              onClick={() => setSelectedIndex(index)}
            >
              {candidate.name}
            </button>
          ))}
        </div>
        <div
          className={styles.callPanel}
          id="call"
          role="tabpanel"
          tabIndex={0}
          aria-labelledby={`tab-${selectedIndex}`}
          style={panelStyle}
        >
          <svg className={styles.cord} viewBox="0 0 1200 500" preserveAspectRatio="none" aria-hidden>
            <path vectorEffect="non-scaling-stroke" d={CORD_PATH} />
          </svg>
          {/* key를 바꿔서 탭을 바꿀 때마다 등장 애니메이션을 다시 재생한다 */}
          <ol className={styles.scenes} key={selectedIndex}>
            {callMode.scenes.map((scene) => (
              <li key={scene.time}>
                <time>{scene.time}</time>
                <img src={`/images/mode-${scene.characterImage}.webp`} alt="" width={640} height={560} />
                {scene.lines.map(([speaker, text]) => (
                  <p key={text} className={speaker === "user" ? styles.userLine : styles.characterLine}>
                    {text}
                  </p>
                ))}
              </li>
            ))}
          </ol>
        </div>
      </div>
    </section>
  );
}
