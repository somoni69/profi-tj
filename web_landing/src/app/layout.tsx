import type { Metadata, Viewport } from "next";
import { Onest } from "next/font/google";
import Header from "@/components/Header";
import Footer from "@/components/Footer";
import { getSiteUrl } from "@/lib/config";
import { OG_IMAGE_HEIGHT, OG_IMAGE_WIDTH } from "@/lib/seo";
import "./globals.css";

const onest = Onest({
  variable: "--font-onest",
  // subsets управляет только preload: @font-face для остальных диапазонов
  // (в том числе таджикских букв, cyrillic-ext) остаётся и грузится по запросу.
  subsets: ["latin", "cyrillic"],
  display: "swap",
});

export const viewport: Viewport = {
  themeColor: "#ffffff",
  width: "device-width",
  initialScale: 1,
};

export const metadata: Metadata = {
  metadataBase: new URL(getSiteUrl()),
  applicationName: "Profi TJ",
  title: {
    default: "Profi TJ — мастера и репетиторы в Таджикистане",
    template: "%s",
  },
  description:
    "Мастера в Душанбе, Худжанде и других городах Таджикистана: сантехники, электрики, ремонт техники, уборка, репетиторы. Опишите задачу: подберём мастера и позвоним. Заявка бесплатная.",
  authors: [{ name: "Profi TJ" }],
  creator: "Profi TJ",
  formatDetection: { telephone: false },
  openGraph: {
    siteName: "Profi TJ",
    locale: "ru_RU",
    type: "website",
    images: [{ url: "/brand/og_image.png", width: OG_IMAGE_WIDTH, height: OG_IMAGE_HEIGHT, alt: "Profi TJ" }],
  },
  twitter: {
    card: "summary_large_image",
    title: "Что-то сломалось? Есть Profi TJ",
    description: "Опишите, что случилось: подберём мастера и позвоним вам. Заявка бесплатная.",
    images: ["/brand/og_image.png"],
  },
  icons: {
    icon: [
      { url: "/brand/favicon.svg", type: "image/svg+xml" },
      { url: "/brand/favicon_32x32.png", sizes: "32x32", type: "image/png" },
    ],
    apple: [{ url: "/brand/apple_touch_icon_180x180.png", sizes: "180x180", type: "image/png" }],
  },
  manifest: "/manifest.webmanifest",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="ru" className={onest.variable} data-scroll-behavior="smooth">
      <body className="font-sans antialiased text-navy bg-white">
        <a
          href="#main"
          className="sr-only focus:not-sr-only focus:absolute focus:left-4 focus:top-4 focus:z-50 focus:rounded-md focus:bg-primary focus:px-4 focus:py-2 focus:text-white"
        >
          Перейти к содержимому
        </a>
        <Header />
        <main id="main">{children}</main>
        <Footer />
      </body>
    </html>
  );
}