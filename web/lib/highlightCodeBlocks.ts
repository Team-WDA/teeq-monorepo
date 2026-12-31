import highlighter from "highlight.js/lib/common";

const CODE_BLOCK_PATTERN = /<pre><code(?: class="language-([\w+#-]+)")?>([\s\S]*?)<\/code><\/pre>/g;

const HTML_ENTITIES: Record<string, string> = {
  "&lt;": "<",
  "&gt;": ">",
  "&quot;": '"',
  "&#39;": "'",
  "&nbsp;": "\u00a0",
  "&amp;": "&",
};

function decodeHtmlEntities(text: string): string {
  return text.replace(/&(?:lt|gt|quot|#39|nbsp|amp);/g, (entity) => HTML_ENTITIES[entity]);
}

// 본문의 코드 블록에 문법 강조 태그를 넣는다. 언어를 고르지 않았거나 모르는 언어면 그대로 둔다
export function highlightCodeBlocks(html: string): string {
  return html.replace(CODE_BLOCK_PATTERN, (block, language: string | undefined, code: string) => {
    if (!language || !highlighter.getLanguage(language)) return block;
    const highlighted = highlighter.highlight(decodeHtmlEntities(code), { language }).value;
    return `<pre><code class="language-${language}">${highlighted}</code></pre>`;
  });
}
