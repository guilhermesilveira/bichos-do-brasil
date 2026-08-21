import { getChatGPTUser } from '@/app/chatgpt-auth';
import { chooseBoosterCard, CollectionChoiceError } from '@/app/collection-store';
import { issuePetActivation } from '@/app/pet-activation';

export async function POST(request: Request) {
  const user = await getChatGPTUser();
  if (!user) return Response.json({ error: 'Faça login para escolher uma carta.' }, { status: 401 });

  const body = await request.json().catch(() => null) as { boosterId?: unknown; petId?: unknown } | null;
  if (typeof body?.boosterId !== 'string' || typeof body.petId !== 'string') {
    return Response.json({ error: 'Escolha inválida.' }, { status: 400 });
  }

  try {
    const result = await chooseBoosterCard(user, body.boosterId, body.petId);
    const activation = await issuePetActivation(user, body.petId);
    return Response.json({
      ...result,
      ...activation,
    });
  } catch (error) {
    if (error instanceof CollectionChoiceError) {
      return Response.json({ error: error.message }, { status: error.status });
    }
    return Response.json({ error: 'Não foi possível escolher esta carta.' }, { status: 500 });
  }
}
