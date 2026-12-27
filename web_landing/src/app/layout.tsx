import type { Metadata, Viewport } from "next";
import { Onest } from "next/font/google";
import Header from "@/components/Header";
import Footer from "@/components/Footer";
import { getSiteUrl } from "@/lib/config";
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
    default: "Profi TJ — проверенные мастера в Таджикистане",
    template: "%s",
  },
  description:
    "Найдите проверенного мастера в Душанбе, Худжанде и других городах Таджикистана: сантехники, электрики, ремонт техники, клининг, репетиторы. Бейдж «Паспорт проверен», рейтинги и отзывы.",
  keywords: [
    "мастера Таджикистан",
    "сантехник Душанбе",
    "электрик Худжанд",
    "ремонт техники",
    "клининг",
    "репетитор",
    "усто",
    "проверенные мастера",
  ],
  authors: [{ name: "Profi TJ" }],
  creator: "Profi TJ",
  formatDetection: { telephone: false },
  openGraph: {
    siteName: "Profi TJ",
    locale: "ru_RU",
    type: "website",
    images: [{ url: "/brand/og_image.png", width: 1024, height: 1024, alt: "Profi TJ" }],
  },
  twitter: {
    // Картинка квадратная 1024×1024: summary, а не обрезанный large image.
    card: "summary",
    title: "Profi TJ — проверенные мастера в Таджикистане",
    description:
      "Оставьте заявку, и проверенные мастера сами откликнутся и предложат цену. Выбор по рейтингу и отзывам.",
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
    <html lang="ru" className={onest.variable}>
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