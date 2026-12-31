import type { Editor } from "@tiptap/core";

type ToolbarButton = {
  label: string;
  title: string;
  run: (editor: Editor) => void;
  isActive?: (editor: Editor) => boolean;
  // 지정하면 조건이 맞을 때만 보인다
  isVisible?: (editor: Editor) => boolean;
};

const CODE_LANGUAGES = [
  ["", "언어 없음"],
  ["bash", "Bash"],
  ["css", "CSS"],
  ["java", "Java"],
  ["javascript", "JavaScript"],
  ["json", "JSON"],
  ["kotlin", "Kotlin"],
  ["python", "Python"],
  ["sql", "SQL"],
  ["swift", "Swift"],
  ["typescript", "TypeScript"],
  ["xml", "HTML/XML"],
  ["yaml", "YAML"],
];

function editLink(editor: Editor): void {
  const previousUrl = (editor.getAttributes("link").href as string | undefined) ?? "";
  const url = window.prompt("링크 주소 (비우면 링크를 지웁니다)", previousUrl);
  if (url === null) return;
  const trimmedUrl = url.trim();
  if (trimmedUrl === "") {
    editor.chain().focus().extendMarkRange("link").unsetLink().run();
    return;
  }
  // 도메인만 적은 주소가 사이트 내부 경로로 열리지 않게 한다
  const href = /^([a-z][a-z0-9+.-]*:|\/|#)/i.test(trimmedUrl) ? trimmedUrl : `https://${trimmedUrl}`;
  if (editor.state.selection.empty && !editor.isActive("link")) {
    editor.chain().focus().insertContent({ type: "text", text: trimmedUrl, marks: [{ type: "link", attrs: { href } }] }).run();
    return;
  }
  editor.chain().focus().extendMarkRange("link").setLink({ href }).run();
}

function insertYoutubeVideo(editor: Editor): void {
  const url = window.prompt("유튜브 주소")?.trim();
  if (!url) return;
  if (!editor.chain().focus().setYoutubeVideo({ src: url }).run()) {
    window.alert("유튜브 주소가 올바르지 않습니다.");
  }
}

const isInTable = (editor: Editor) => editor.isActive("table");

function createButtons(pickFiles: (accept: string) => void): ToolbarButton[] {
  const heading = (level: 2 | 3 | 4): ToolbarButton => ({
    label: `제목 ${level - 1}`,
    title: `제목 ${level - 1}단계`,
    run: (editor) => editor.chain().focus().toggleHeading({ level }).run(),
    isActive: (editor) => editor.isActive("heading", { level }),
  });
  return [
    heading(2),
    heading(3),
    heading(4),
    { label: "굵게", title: "굵게 (⌘B)", run: (editor) => editor.chain().focus().toggleBold().run(), isActive: (editor) => editor.isActive("bold") },
    { label: "기울임", title: "기울임 (⌘I)", run: (editor) => editor.chain().focus().toggleItalic().run(), isActive: (editor) => editor.isActive("italic") },
    { label: "취소선", title: "취소선", run: (editor) => editor.chain().focus().toggleStrike().run(), isActive: (editor) => editor.isActive("strike") },
    { label: "코드", title: "인라인 코드", run: (editor) => editor.chain().focus().toggleCode().run(), isActive: (editor) => editor.isActive("code") },
    { label: "링크", title: "링크", run: editLink, isActive: (editor) => editor.isActive("link") },
    { label: "인용", title: "인용", run: (editor) => editor.chain().focus().toggleBlockquote().run(), isActive: (editor) => editor.isActive("blockquote") },
    { label: "목록", title: "글머리 목록", run: (editor) => editor.chain().focus().toggleBulletList().run(), isActive: (editor) => editor.isActive("bulletList") },
    { label: "번호 목록", title: "번호 목록", run: (editor) => editor.chain().focus().toggleOrderedList().run(), isActive: (editor) => editor.isActive("orderedList") },
    { label: "코드 블록", title: "코드 블록", run: (editor) => editor.chain().focus().toggleCodeBlock().run(), isActive: (editor) => editor.isActive("codeBlock") },
    { label: "표", title: "표 넣기", run: (editor) => editor.chain().focus().insertTable({ rows: 3, cols: 2, withHeaderRow: true }).run() },
    { label: "이미지", title: "이미지 올리기 (JPEG, PNG, WebP 10MB 이하)", run: () => pickFiles("image/jpeg,image/png,image/webp") },
    { label: "동영상", title: "동영상 올리기 (MP4, WebM 50MB 이하)", run: () => pickFiles("video/mp4,video/webm") },
    { label: "유튜브", title: "유튜브 링크 넣기", run: insertYoutubeVideo },
    { label: "구분선", title: "구분선", run: (editor) => editor.chain().focus().setHorizontalRule().run() },
    { label: "되돌리기", title: "되돌리기 (⌘Z)", run: (editor) => editor.chain().focus().undo().run() },
    { label: "다시 실행", title: "다시 실행 (⇧⌘Z)", run: (editor) => editor.chain().focus().redo().run() },
    { label: "행 추가", title: "아래에 행 추가", run: (editor) => editor.chain().focus().addRowAfter().run(), isVisible: isInTable },
    { label: "행 삭제", title: "행 삭제", run: (editor) => editor.chain().focus().deleteRow().run(), isVisible: isInTable },
    { label: "열 추가", title: "오른쪽에 열 추가", run: (editor) => editor.chain().focus().addColumnAfter().run(), isVisible: isInTable },
    { label: "열 삭제", title: "열 삭제", run: (editor) => editor.chain().focus().deleteColumn().run(), isVisible: isInTable },
    { label: "표 삭제", title: "표 삭제", run: (editor) => editor.chain().focus().deleteTable().run(), isVisible: isInTable },
  ];
}

function createCodeLanguageSelect(editor: Editor): HTMLSelectElement {
  const select = document.createElement("select");
  select.className = "select select-sm";
  select.setAttribute("aria-label", "코드 언어");
  select.append(...CODE_LANGUAGES.map(([value, label]) => new Option(label, value)));
  select.addEventListener("change", () => {
    editor.chain().focus().updateAttributes("codeBlock", { language: select.value || null }).run();
  });
  return select;
}

export function mountEditorToolbar(container: HTMLElement, editor: Editor, pickFiles: (accept: string) => void): void {
  const languageSelect = createCodeLanguageSelect(editor);
  const entries = createButtons(pickFiles).map((definition) => {
    const button = document.createElement("button");
    button.type = "button";
    button.className = "btn btn-sm btn-ghost";
    button.textContent = definition.label;
    button.title = definition.title;
    // 본문 선택 영역이 풀리지 않게 한다
    button.addEventListener("mousedown", (event) => event.preventDefault());
    button.addEventListener("click", () => definition.run(editor));
    return { definition, button };
  });
  container.append(...entries.map(({ button }) => button), languageSelect);

  const refresh = () => {
    for (const { definition, button } of entries) {
      if (definition.isVisible) button.hidden = !definition.isVisible(editor);
      if (definition.isActive) button.setAttribute("aria-pressed", String(definition.isActive(editor)));
    }
    languageSelect.hidden = !editor.isActive("codeBlock");
    languageSelect.value = (editor.getAttributes("codeBlock").language as string | null) ?? "";
  };
  editor.on("transaction", refresh);
  refresh();
}
