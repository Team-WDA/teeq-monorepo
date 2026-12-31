import type { CSSProperties } from "react";
import styles from "./PhoneScreenshotFrame.module.scss";

type Props = {
  imageUrl: string;
  description: string;
  // 부모 상자 기준 위치와 폰 너비(%)
  widthPercent: number;
  position: Pick<CSSProperties, "left" | "right" | "top">;
};

// 폰 테두리는 이미지가 아니라 CSS로 그린다. 부모는 container-type: inline-size여야 한다
export default function PhoneScreenshotFrame({ imageUrl, description, widthPercent, position }: Props) {
  return (
    <div className={styles.phone} style={{ ...position, "--w": widthPercent } as CSSProperties}>
      <img src={imageUrl} alt={description} loading="lazy" />
      <i />
    </div>
  );
}
