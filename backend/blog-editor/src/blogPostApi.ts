export type BlogPostStatus = "DRAFT" | "PUBLISHED" | "PRIVATE";

export type BlogPostUpdateRequest = {
  slug: string;
  title: string;
  summary: string;
  category: string | null;
  coverImageKey: string | null;
  coverBackgroundColor: string;
  authorName: string;
  publishedDate: string | null;
  body: string;
};

export type SavedBlogPost = { status: BlogPostStatus; publishedDate: string | null };

export type UploadedMedia = { key: string; url: string };

function readMeta(name: string): string {
  return document.querySelector<HTMLMetaElement>(`meta[name="${name}"]`)?.content ?? "";
}

async function toErrorMessage(response: Response): Promise<string> {
  if (response.status === 401 || response.status === 403) {
    return "로그인이 만료됐습니다. 새 탭에서 로그인한 뒤 이 화면을 새로고침하세요. 저장하지 않은 내용은 먼저 복사해 두세요.";
  }
  const error = (await response.json().catch(() => null)) as { errorMessage?: string } | null;
  if (error?.errorMessage) return error.errorMessage;
  // 서버 앞의 nginx가 본문 크기 제한으로 막으면 JSON이 오지 않는다
  if (response.status === 413) return "파일이 서버가 받을 수 있는 크기를 넘었습니다.";
  return "요청을 처리하지 못했습니다. 잠시 뒤 다시 시도하세요.";
}

export class BlogPostApi {
  constructor(
    private readonly baseUrl: string,
    private readonly blogPostId: string,
  ) {}

  update(request: BlogPostUpdateRequest): Promise<SavedBlogPost> {
    return this.sendJson("PUT", `/${this.blogPostId}`, request);
  }

  changeStatus(status: BlogPostStatus): Promise<SavedBlogPost> {
    return this.sendJson("PATCH", `/${this.blogPostId}/status`, { status });
  }

  uploadImage(file: File): Promise<UploadedMedia> {
    return this.upload("/images", file);
  }

  uploadVideo(file: File): Promise<UploadedMedia> {
    return this.upload("/videos", file);
  }

  private sendJson<T>(method: string, path: string, body: object): Promise<T> {
    return this.send(method, path, JSON.stringify(body), { "Content-Type": "application/json" });
  }

  private upload(path: string, file: File): Promise<UploadedMedia> {
    const formData = new FormData();
    formData.append("file", file);
    return this.send("POST", path, formData, {});
  }

  private async send<T>(method: string, path: string, body: BodyInit, headers: Record<string, string>): Promise<T> {
    const response = await fetch(this.baseUrl + path, {
      method,
      body,
      headers: { ...headers, [readMeta("_csrf_header")]: readMeta("_csrf") },
    }).catch(() => {
      throw new Error("서버에 연결하지 못했습니다. 네트워크를 확인하세요.");
    });
    if (!response.ok) throw new Error(await toErrorMessage(response));
    return (await response.json()) as T;
  }
}
