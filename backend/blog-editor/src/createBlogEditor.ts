import { Editor } from "@tiptap/core";
import { CodeBlockLowlight } from "@tiptap/extension-code-block-lowlight";
import { TableKit } from "@tiptap/extension-table";
import { Youtube } from "@tiptap/extension-youtube";
import { Placeholder } from "@tiptap/extensions";
import StarterKit from "@tiptap/starter-kit";
import { common, createLowlight } from "lowlight";
import { ImageFigure, VideoFigure } from "./mediaFigure";

type Options = {
  element: HTMLElement;
  content: string;
  onChange: () => void;
  onFiles: (files: File[]) => void;
};

function mediaFilesOf(transfer: DataTransfer | null): File[] {
  return [...(transfer?.files ?? [])].filter((file) => /^(image|video)\//.test(file.type));
}

export function createBlogEditor({ element, content, onChange, onFiles }: Options): Editor {
  const editor: Editor = new Editor({
    element,
    content,
    extensions: [
      StarterKit.configure({
        codeBlock: false,
        underline: false,
        // 제목 1은 글 제목이 쓰므로 본문은 2단계부터 시작한다
        heading: { levels: [2, 3, 4] },
        link: { openOnClick: false, defaultProtocol: "https", HTMLAttributes: { rel: "noopener noreferrer" } },
      }),
      CodeBlockLowlight.configure({ lowlight: createLowlight(common) }),
      TableKit.configure({ table: { resizable: false } }),
      Youtube.configure({ nocookie: true, width: 720, height: 405 }),
      ImageFigure,
      VideoFigure,
      Placeholder.configure({
        includeChildren: true,
        placeholder: ({ node }) => {
          if (node.type.name === "imageFigure" || node.type.name === "videoFigure") return "설명 (선택)";
          return node.type.name === "paragraph" ? "본문을 입력하세요. 이미지와 동영상은 끌어 놓거나 붙여넣을 수 있습니다." : "";
        },
      }),
    ],
    editorProps: {
      attributes: { class: "blog-post-content", "aria-label": "본문" },
      handlePaste: (_view, event) => {
        const files = mediaFilesOf(event.clipboardData);
        // 표 계산·문서 프로그램은 글과 함께 그림 파일도 넣으므로 글이 있으면 글을 붙여넣는다
        if (files.length === 0 || event.clipboardData?.getData("text/plain")) return false;
        onFiles(files);
        return true;
      },
      handleDrop: (view, event, _slice, moved) => {
        const files = mediaFilesOf(event.dataTransfer);
        if (moved || files.length === 0) return false;
        event.preventDefault();
        const position = view.posAtCoords({ left: event.clientX, top: event.clientY });
        if (position) editor.commands.setTextSelection(position.pos);
        onFiles(files);
        return true;
      },
    },
    onUpdate: onChange,
  });
  return editor;
}

export function insertMedia(editor: Editor, type: "imageFigure" | "videoFigure", source: string): void {
  editor.chain().focus().insertContent([{ type, attrs: { src: source } }, { type: "paragraph" }]).run();
}
