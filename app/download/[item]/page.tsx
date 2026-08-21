import { notFound, redirect } from 'next/navigation';
import { requireChatGPTUser } from '@/app/chatgpt-auth';
import { touchCollectionUser, userCanDownloadPet } from '@/app/collection-store';
import { getDownloadItem } from '@/app/download-catalog';

export const dynamic = 'force-dynamic';

export default async function DownloadPage({ params }: { params: Promise<{ item: string }> }) {
  const { item } = await params;
  const downloadItem = getDownloadItem(item);
  if (!downloadItem) notFound();

  const user = await requireChatGPTUser(`/download/${encodeURIComponent(item)}`);
  await touchCollectionUser(user);
  if (downloadItem.kind === 'pet' && !(await userCanDownloadPet(user.id, downloadItem.id))) {
    redirect(`/minha-colecao?bloqueado=${encodeURIComponent(downloadItem.id)}`);
  }
  redirect(`/api/download/${encodeURIComponent(item)}`);
}
