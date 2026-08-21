import { getChatGPTUser } from '@/app/chatgpt-auth';
import { openDailyBooster } from '@/app/collection-store';

export async function POST() {
  const user = await getChatGPTUser();
  if (!user) return Response.json({ error: 'Faça login para abrir seu booster.' }, { status: 401 });

  try {
    const booster = await openDailyBooster(user);
    return Response.json({ booster });
  } catch (error) {
    return Response.json(
      { error: error instanceof Error ? error.message : 'Não foi possível abrir o booster.' },
      { status: 500 },
    );
  }
}
