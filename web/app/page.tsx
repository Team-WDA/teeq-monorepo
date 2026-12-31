import AppDownloadSection from "@/components/AppDownloadSection";
import CallModesSection from "@/components/CallModesSection";
import FrequentlyAskedQuestionsSection from "@/components/FrequentlyAskedQuestionsSection";
import HeroSection from "@/components/HeroSection";
import LatestBlogPostsSection from "@/components/LatestBlogPostsSection";
import ServiceIntroductionSection from "@/components/ServiceIntroductionSection";
import { getBlogPosts } from "@/lib/blogPosts";

export const revalidate = 60;

const LATEST_BLOG_POST_COUNT = 3;

export default async function HomePage() {
  const latestBlogPosts = (await getBlogPosts()).slice(0, LATEST_BLOG_POST_COUNT);
  return (
    <>
      <HeroSection />
      <ServiceIntroductionSection />
      <CallModesSection />
      {latestBlogPosts.length > 0 && <LatestBlogPostsSection blogPosts={latestBlogPosts} />}
      <FrequentlyAskedQuestionsSection />
      <AppDownloadSection />
    </>
  );
}
