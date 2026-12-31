import type { Editor } from "@tiptap/core";
import { BlogPostApi, type BlogPostStatus, type BlogPostUpdateRequest, type SavedBlogPost } from "./blogPostApi";
import { showBlogPostPreview } from "./blogPostPreview";
import { createBlogEditor, insertMedia } from "./createBlogEditor";
import { mountEditorToolbar } from "./editorToolbar";

declare global {
  interface Window {
    // 관리자 공통 셸(shell.html)의 확인 모달
    confirmDialog(source: HTMLElement, onConfirm: () => void): void;
  }
}

const AUTO_SAVE_DELAY_MILLIS = 2000;

const STATUS_LABELS: Record<BlogPostStatus, string> = { DRAFT: "임시저장", PUBLISHED: "발행", PRIVATE: "비공개" };

function getElement<T extends HTMLElement>(selector: string): T {
  const element = document.querySelector<T>(selector);
  if (!element) throw new Error(`화면 요소가 없습니다: ${selector}`);
  return element;
}

function pickFiles(accept: string, onPicked: (files: File[]) => void): void {
  const input = document.createElement("input");
  input.type = "file";
  input.accept = accept;
  input.addEventListener("change", () => onPicked([...(input.files ?? [])]));
  input.click();
}

const form = getElement<HTMLFormElement>("#blog-post-form");
const saveStateText = getElement("#blog-post-save-state");
const errorText = getElement("#blog-post-error");
const cover = getElement("#blog-post-cover");
const previewDialog = getElement<HTMLDialogElement>("#blog-post-preview");
const api = new BlogPostApi(form.dataset.apiUrl ?? "", form.dataset.blogPostId ?? "");

let status = form.dataset.status as BlogPostStatus;
let coverUrl = cover.dataset.url ?? "";
let changeCount = 0;
let savedChangeCount = 0;
let uploadingCount = 0;
let autoSaveTimer: number | undefined;
// 저장 요청이 겹쳐 이전 내용이 나중에 도착하지 않도록 순서대로 보낸다
let requestQueue: Promise<unknown> = Promise.resolve();

function getField<T extends HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>(name: string): T {
  return form.elements.namedItem(name) as T;
}

function showError(message: string): void {
  errorText.textContent = message;
  errorText.hidden = message === "";
}

function reportFailure(error: unknown): void {
  showError(error instanceof Error ? error.message : "요청을 처리하지 못했습니다.");
}

function refreshStatus(saved: SavedBlogPost): void {
  status = saved.status;
  if (saved.publishedDate) getField("publishedDate").value = saved.publishedDate;
  renderStatus();
}

function renderStatus(): void {
  getElement("#blog-post-status").textContent = STATUS_LABELS[status];
  getElement('[data-action="publish"]').hidden = status === "PUBLISHED";
  getElement('[data-action="unpublish"]').hidden = status !== "PUBLISHED";
  getElement('[data-action="save"]').textContent = status === "PUBLISHED" ? "저장하고 사이트에 반영" : "저장";
  getField<HTMLInputElement>("slug").readOnly = status !== "DRAFT";
}

function renderCover(): void {
  cover.style.background = getField("coverBackgroundColor").value;
  if (!coverUrl) return;
  const image = document.createElement("img");
  image.src = coverUrl;
  image.alt = "표지";
  cover.replaceChildren(image);
}

function toRequest(): BlogPostUpdateRequest {
  return {
    slug: getField("slug").value.trim(),
    title: getField("title").value,
    summary: getField("summary").value,
    category: getField("category").value || null,
    coverImageKey: getField("coverImageKey").value || null,
    coverBackgroundColor: getField("coverBackgroundColor").value,
    authorName: getField("authorName").value,
    publishedDate: getField("publishedDate").value || null,
    body: editor.getHTML(),
  };
}

function save(): Promise<void> {
  window.clearTimeout(autoSaveTimer);
  const task = requestQueue.then(async () => {
    const savingChangeCount = changeCount;
    saveStateText.textContent = "저장하는 중…";
    try {
      refreshStatus(await api.update(toRequest()));
    } catch (error) {
      saveStateText.textContent = "저장하지 못했습니다";
      throw error;
    }
    savedChangeCount = savingChangeCount;
    showError("");
    const time = new Date().toLocaleTimeString("ko-KR", { hour: "2-digit", minute: "2-digit", second: "2-digit" });
    saveStateText.textContent = savedChangeCount === changeCount ? `${time} 저장됨` : "저장하지 않은 변경이 있습니다";
  });
  requestQueue = task.catch(() => undefined);
  return task;
}

// 발행했거나 비공개인 글은 고치는 도중의 내용이 반영되지 않도록 저장 버튼으로만 저장한다
function markChanged(): void {
  changeCount += 1;
  saveStateText.textContent = "저장하지 않은 변경이 있습니다";
  if (status !== "DRAFT") return;
  window.clearTimeout(autoSaveTimer);
  autoSaveTimer = window.setTimeout(() => void save().catch(reportFailure), AUTO_SAVE_DELAY_MILLIS);
}

async function changeStatus(target: BlogPostStatus): Promise<void> {
  await save();
  refreshStatus(await api.changeStatus(target));
}

async function uploadWithProgress<T>(file: File, upload: () => Promise<T>): Promise<T> {
  uploadingCount += 1;
  saveStateText.textContent = `${file.name} 올리는 중…`;
  try {
    return await upload();
  } finally {
    uploadingCount -= 1;
    if (uploadingCount === 0) saveStateText.textContent = "";
  }
}

async function insertFiles(files: File[]): Promise<void> {
  showError("");
  for (const file of files) {
    const isVideo = file.type.startsWith("video/");
    const { url } = await uploadWithProgress(file, () => (isVideo ? api.uploadVideo(file) : api.uploadImage(file)));
    insertMedia(editor, isVideo ? "videoFigure" : "imageFigure", url);
  }
}

async function replaceCover(file: File): Promise<void> {
  showError("");
  const { key, url } = await uploadWithProgress(file, () => api.uploadImage(file));
  getField("coverImageKey").value = key;
  coverUrl = url;
  renderCover();
  markChanged();
}

function openPreview(): void {
  const { title, authorName, publishedDate, coverBackgroundColor, body } = toRequest();
  const category = getField<HTMLSelectElement>("category").selectedOptions[0];
  const meta = [category?.value ? category.text : "", publishedDate ?? "", authorName].filter(Boolean).join(" · ");
  showBlogPostPreview(previewDialog, { title, meta, coverUrl, coverBackgroundColor, body });
}

// 요청이 끝날 때까지 버튼을 잠가 두 번 누르는 것을 막는다
async function runLocked(button: HTMLButtonElement, action: () => Promise<void>): Promise<void> {
  if (uploadingCount > 0) {
    showError("파일을 모두 올린 뒤 다시 눌러 주세요.");
    return;
  }
  button.disabled = true;
  try {
    await action();
  } catch (error) {
    reportFailure(error);
  } finally {
    button.disabled = false;
  }
}

function confirmStatusChange(button: HTMLButtonElement, title: string, message: string, target: BlogPostStatus): void {
  button.dataset.confirmTitle = title;
  button.dataset.confirmMessage = message;
  window.confirmDialog(button, () => void runLocked(button, () => changeStatus(target)));
}

const actions: Record<string, (button: HTMLButtonElement) => void> = {
  preview: openPreview,
  "close-preview": () => previewDialog.close(),
  save: (button) => void runLocked(button, save),
  publish: (button) =>
    confirmStatusChange(button, "글을 발행할까요?", "약 1분 안에 사이트에 공개되고, 글 주소는 더 이상 바꿀 수 없습니다.", "PUBLISHED"),
  unpublish: (button) =>
    confirmStatusChange(button, "비공개로 전환할까요?", "약 1분 안에 사이트에서 사라집니다. 다시 발행할 수 있습니다.", "PRIVATE"),
  cover: () =>
    pickFiles("image/jpeg,image/png,image/webp", ([file]) => {
      if (file) void replaceCover(file).catch(reportFailure);
    }),
};

const editor: Editor = createBlogEditor({
  element: getElement("#blog-editor"),
  content: getElement<HTMLTextAreaElement>("#blog-post-body").value,
  onChange: markChanged,
  onFiles: (files) => void insertFiles(files).catch(reportFailure),
});

mountEditorToolbar(getElement("#blog-editor-toolbar"), editor, (accept) =>
  pickFiles(accept, (files) => void insertFiles(files).catch(reportFailure)),
);

document.addEventListener("click", (event) => {
  const button = (event.target as HTMLElement).closest<HTMLButtonElement>("button[data-action]");
  if (button) actions[button.dataset.action ?? ""]?.(button);
});
form.addEventListener("input", (event) => {
  // 본문 변경은 에디터의 onChange가 알린다
  if (!(event.target as HTMLElement).closest("#blog-editor, #blog-editor-toolbar")) markChanged();
});
form.addEventListener("submit", (event) => event.preventDefault());
getField("coverBackgroundColor").addEventListener("input", renderCover);
window.addEventListener("beforeunload", (event) => {
  if (changeCount !== savedChangeCount || uploadingCount > 0) event.preventDefault();
});

renderStatus();
renderCover();
