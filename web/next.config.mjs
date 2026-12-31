/** @type {import('next').NextConfig} */
const nextConfig = {
  // Docker 이미지에 실행에 필요한 파일만 담는다
  output: "standalone",
};

export default nextConfig;
