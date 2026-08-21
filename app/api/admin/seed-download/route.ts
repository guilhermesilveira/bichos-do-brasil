import { env } from 'cloudflare:workers';
import { getDownloadItem } from '@/app/download-catalog';

const MAX_FILE_BYTES = 80 * 1024 * 1024;

export async function PUT(request: Request) {
  const authorization = request.headers.get('authorization');
  const expected = env.SEED_DOWNLOAD_TOKEN;
  if (!expected || authorization !== `Bearer ${expected}`) {
    return Response.json({ error: 'Não autorizado.' }, { status: 403 });
  }

  const itemId = new URL(request.url).searchParams.get('item') ?? '';
  const item = getDownloadItem(itemId);
  if (!item) {
    return Response.json({ error: 'Item desconhecido.' }, { status: 404 });
  }

  const size = Number(request.headers.get('content-length'));
  if (!Number.isFinite(size) || size <= 0 || size > MAX_FILE_BYTES) {
    return Response.json({ error: 'Tamanho de arquivo inválido.' }, { status: 413 });
  }

  const body = await request.arrayBuffer();
  if (body.byteLength !== size) {
    return Response.json({ error: 'Upload incompleto.' }, { status: 400 });
  }

  await env.DOWNLOADS.put(item.storageKey, body, {
    httpMetadata: { contentType: item.contentType },
    customMetadata: { itemId: item.id, filename: item.filename },
  });

  return Response.json({ item: item.id, bytes: body.byteLength });
}
