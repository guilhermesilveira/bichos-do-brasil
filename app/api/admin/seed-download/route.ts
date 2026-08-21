import { env } from 'cloudflare:workers';
import { getDownloadItem } from '@/app/download-catalog';

const maximumFileBytes = 80 * 1024 * 1024;

export async function PUT(request: Request) {
  const expected = env.SEED_DOWNLOAD_TOKEN;
  if (!expected || request.headers.get('Authorization') !== `Bearer ${expected}`) {
    return Response.json({ error: 'Não autorizado.' }, { status: 403 });
  }

  const item = getDownloadItem(new URL(request.url).searchParams.get('item') ?? '');
  if (!item) return Response.json({ error: 'Item desconhecido.' }, { status: 404 });

  const size = Number(request.headers.get('Content-Length'));
  if (!Number.isFinite(size) || size <= 0 || size > maximumFileBytes) {
    return Response.json({ error: 'Tamanho de arquivo inválido.' }, { status: 413 });
  }

  const body = await request.arrayBuffer();
  if (body.byteLength !== size) return Response.json({ error: 'Upload incompleto.' }, { status: 400 });

  await env.DOWNLOADS.put(item.storageKey, body, {
    httpMetadata: { contentType: item.contentType },
    customMetadata: { itemId: item.id, filename: item.filename },
  });
  return Response.json({ item: item.id, bytes: body.byteLength });
}
