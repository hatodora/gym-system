import "./globals.css";

export const metadata = {
  title: "Workout Master: v24 (Cloud Sync)",
  description: "ワークアウト管理アプリ - クラウド同期対応",
};

export const viewport = {
  width: "device-width",
  initialScale: 1,
  maximumScale: 1,
  userScalable: false,
};

export default function RootLayout({ children }) {
  return (
    <html lang="ja">
      <head>
        <link rel="icon" href="data:;base64,iVBORw0KGgo=" />
      </head>
      <body>{children}</body>
    </html>
  );
}
