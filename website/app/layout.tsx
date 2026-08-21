import type { Metadata } from 'next';
import { Nunito, Space_Mono } from 'next/font/google';
import './globals.css';

const nunito = Nunito({ variable: '--font-nunito', subsets: ['latin'] });
const spaceMono = Space_Mono({
  variable: '--font-space-mono',
  subsets: ['latin'],
  weight: ['400', '700'],
});

export const metadata: Metadata = {
  metadataBase: new URL('https://bichos-do-brasil.guilherme-silveira.chatgpt.site'),
  title: 'Bichos do Brasil — seu bichinho de tela',
  description: 'Bichinhos brasileiros, fofinhos e matemáticos que seguem o cursor no macOS.',
  openGraph: {
    title: 'Bichos do Brasil',
    description: 'Um bichinho brasileiro na sua tela.',
    url: '/',
    siteName: 'Bichos do Brasil',
    locale: 'pt_BR',
    type: 'website',
    images: [{ url: '/og.png', width: 1200, height: 630, alt: 'Bichos do Brasil com a Mobivara' }],
  },
  twitter: {
    card: 'summary_large_image',
    title: 'Bichos do Brasil',
    description: 'Um bichinho brasileiro na sua tela.',
    images: ['/og.png'],
  },
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="pt-BR">
      <body className={`${nunito.variable} ${spaceMono.variable}`}>{children}</body>
    </html>
  );
}
