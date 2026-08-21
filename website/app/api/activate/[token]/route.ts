import { consumePetActivation, PetActivationError } from '@/app/pet-activation';

export const dynamic = 'force-dynamic';

export function GET() {
  return Response.json(
    { error: 'Use o aplicativo Bichos do Brasil para ativar este passe.' },
    { status: 405, headers: { Allow: 'POST' } },
  );
}

export async function POST(_request: Request, { params }: { params: Promise<{ token: string }> }) {
  const { token } = await params;

  try {
    const activation = await consumePetActivation(token);
    const headers = new Headers();
    activation.object.writeHttpMetadata(headers);
    headers.set('Content-Type', activation.item.contentType);
    headers.set('Content-Length', String(activation.object.size));
    headers.set('Content-Disposition', `attachment; filename="${activation.item.filename}"`);
    headers.set('Cache-Control', 'private, no-store');
    headers.set('X-Content-Type-Options', 'nosniff');
    return new Response(activation.object.body, { headers });
  } catch (error) {
    if (error instanceof PetActivationError) {
      return Response.json({ error: error.message }, { status: error.status });
    }
    return Response.json({ error: 'Não foi possível ativar este bichinho.' }, { status: 500 });
  }
}
