import { mergeAttributes, Node } from "@tiptap/core";

type MediaFigureOptions = {
  name: string;
  mediaTag: "img" | "video";
  mediaAttributes: Record<string, string>;
};

// 데이터 URL 이미지는 본문을 수 MB로 키우므로 받지 않는다(파일은 업로드로 넣는다)
function readSource(media: Element | null): { src: string } | false {
  const source = media?.getAttribute("src");
  return source && !source.startsWith("data:") ? { src: source } : false;
}

// 설명(caption)을 쓸 수 있는 이미지·동영상 블록. 사이트에는 <figure><img|video><figcaption>으로 나간다
function createMediaFigure({ name, mediaTag, mediaAttributes }: MediaFigureOptions) {
  return Node.create({
    name,
    group: "block",
    content: "inline*",
    draggable: true,
    isolating: true,

    addAttributes() {
      return { src: { default: null, rendered: false } };
    },

    parseHTML() {
      return [
        {
          tag: "figure",
          contentElement: (figure) => figure.querySelector("figcaption") ?? document.createElement("figcaption"),
          getAttrs: (figure) => readSource(figure.querySelector(mediaTag)),
        },
        { tag: mediaTag, getAttrs: (media) => readSource(media) },
      ];
    },

    renderHTML({ node, HTMLAttributes }) {
      return [
        "figure",
        mergeAttributes(HTMLAttributes),
        [mediaTag, { src: node.attrs.src, ...mediaAttributes }],
        ["figcaption", 0],
      ];
    },

    addKeyboardShortcuts() {
      return {
        // 설명에서 Enter를 누르면 새 문단으로 나간다
        Enter: ({ editor }) => {
          const { $from } = editor.state.selection;
          if ($from.parent.type.name !== name) return false;
          const positionAfter = $from.after();
          return editor
            .chain()
            .insertContentAt(positionAfter, { type: "paragraph" })
            .setTextSelection(positionAfter + 1)
            .run();
        },
        // 빈 설명에서 Backspace를 누르면 블록을 지운다
        Backspace: ({ editor }) => {
          const { $from, empty } = editor.state.selection;
          if (!empty || $from.parent.type.name !== name || $from.parent.content.size > 0) return false;
          return editor.commands.deleteRange({ from: $from.before(), to: $from.after() });
        },
      };
    },
  });
}

export const ImageFigure = createMediaFigure({
  name: "imageFigure",
  mediaTag: "img",
  mediaAttributes: { alt: "", loading: "lazy" },
});

export const VideoFigure = createMediaFigure({
  name: "videoFigure",
  mediaTag: "video",
  mediaAttributes: { controls: "", playsinline: "", preload: "metadata" },
});
