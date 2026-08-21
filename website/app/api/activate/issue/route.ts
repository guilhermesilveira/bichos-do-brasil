import { getChatGPTUser } from '@/app/chatgpt-auth';
import { issuePetActivation, PetActivationError } from '@/app/pet-activation';

export async function POST(request: Request) {
  const requestOrigin = new URL(request.url).origin;
  const origin = request.headers.get('Origin');
  const fetchSite = request.headers.get('Sec-Fetch-Site');
  if ((origin && origin !== requestOrigin) || (fetchSite && fetchSite !== 'same-origin')) {
    return Response.json({ error: 'Origem de ativação inválida.' }, { status: 403 });
  }

  const user = await getChatGPTUser();
  if (!user) return Response.json({ error: 'Faça login para ativar um bichinho.' }, { status: 401 });

  const body = await request.json().catch(() => null) as { petId?: unknown } | null;
  if (typeof body?.petId !== 'string') {
    return Response.json({ error: 'Escolha inválida.' }, { status: 400 });
  }

  try {
    return Response.json(await issuePetActivation(user, body.petId), {
      headers: { 'Cache-Control': 'private, no-store' },
    });
  } catch (error) {
    if (error instanceof PetActivationError) {
      return Response.json({ error: error.message }, { status: error.status });
    }
    return Response.json({ error: 'Não foi possível abrir o aplicativo.' }, { status: 500 });
  }
}
