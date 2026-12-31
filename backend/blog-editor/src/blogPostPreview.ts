import highlighter from "highlight.js/lib/common";

type PreviewContent = {
  title: string;
  meta: string;
  coverUrl: string;
  coverBackgroundColor: string;
  body: string;
};

function createElement(tag: string, className: string, text = ""): HTMLElement {
  const element = document.createElement(tag);
  element.className = className;
  element.textContent = text;
  return element;
}

export function showBlogPostPreview(dialog: HTMLDialogElement, content: PreviewContent): void {
  const cover = createElement("div", "blog-post-cover");
  cover.style.background = content.coverBackgroundColor;
  if (content.coverUrl) {
    const image = document.createElement("img");
    image.src = content.coverUrl;
    image.alt = "";
    cover.append(image);
  }
  const body = createElement("div", "blog-post-content");
  body.innerHTML = content.body;
  body
    .querySelectorAll<HTMLElement>('pre code[class^="language-"]')
    .forEach((codeBlock) => highlighter.highlightElement(codeBlock));

  dialog.querySelector("article")?.replaceChildren(
    createElement("h1", "blog-post-preview-title", content.title || "(제목 없음)"),
    createElement("p", "muted", content.meta),
    cover,
    body,
  );
  dialog.showModal();
  dialog.scrollTop = 0;
}
