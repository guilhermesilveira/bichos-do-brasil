import { env } from 'cloudflare:workers';
import { getChatGPTUser } from '@/app/chatgpt-auth';
import { touchCollectionUser, userCanDownloadPet } from '@/app/collection-store';
import { getDownloadItem } from '@/app/download-catalog';

export const dynamic = 'force-dynamic';

export async function GET(_request: Request, { params }: { params: Promise<{ item: string }> }) {
  const user = await getChatGPTUser();
  if (!user) {
    return Response.json({ error: 'Faça login para baixar.' }, { status: 401 });
  }

  const { item: itemId } = await params;
  const item = getDownloadItem(itemId);
  if (!item) {
    return Response.json({ error: 'Download não encontrado.' }, { status: 404 });
  }

  await touchCollectionUser(user);
  if (item.kind === 'pet' && !(await userCanDownloadPet(user.id, item.id))) {
    return Response.json(
      { error: 'Este bichinho ainda não faz parte da sua coleção.' },
      { status: 403 },
    );
  }

  const object = await env.DOWNLOADS.get(item.storageKey);
  if (!object) {
    return Response.json({ error: 'Arquivo temporariamente indisponível.' }, { status: 503 });
  }

  await env.DB.prepare(
    `INSERT INTO download_events
      (user_id, user_email, item_id, item_type, filename, downloaded_at)
     VALUES (?, ?, ?, ?, ?, ?)`,
  )
    .bind(user.id, user.email, item.id, item.kind, item.filename, Date.now())
    .run();

  const responseHeaders = new Headers();
  object.writeHttpMetadata(responseHeaders);
  responseHeaders.set('Content-Type', item.contentType);
  responseHeaders.set('Content-Length', String(object.size));
  responseHeaders.set('Content-Disposition', `attachment; filename="${item.filename}"`);
  responseHeaders.set('Cache-Control', 'private, no-store');
  responseHeaders.set('X-Content-Type-Options', 'nosniff');

  return new Response(object.body, { headers: responseHeaders });
}
