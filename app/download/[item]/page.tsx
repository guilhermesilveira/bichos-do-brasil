import { notFound, redirect } from 'next/navigation';
import { requireChatGPTUser } from '@/app/chatgpt-auth';
import { getDownloadItem } from '@/app/download-catalog';

export const dynamic = 'force-dynamic';

export default async function DownloadPage({ params }: { params: Promise<{ item: string }> }) {
  const { item } = await params;
  if (!getDownloadItem(item)) notFound();

  await requireChatGPTUser(`/download/${encodeURIComponent(item)}`);
  redirect(`/api/download/${encodeURIComponent(item)}`);
}
