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
  title: 'Bichos do Brasil — seu bichinho de tela',
  description: 'Bichinhos brasileiros, fofinhos e matemáticos que seguem o cursor no macOS.',
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="pt-BR">
      <body className={`${nunito.variable} ${spaceMono.variable}`}>{children}</body>
    </html>
  );
}
