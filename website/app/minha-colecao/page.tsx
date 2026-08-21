import { requireChatGPTUser } from '@/app/chatgpt-auth';
import { getCollectionSnapshot } from '@/app/collection-store';
import { petById } from '@/app/pet-catalog';
import CollectionClient from './collection-client';

export const dynamic = 'force-dynamic';

export default function MyCollectionPage({
  searchParams,
}: {
  searchParams: Promise<{ bloqueado?: string }>;
}) {
  return <CollectionPageContent searchParams={searchParams} />;
}

async function CollectionPageContent({
  searchParams,
}: {
  searchParams: Promise<{ bloqueado?: string }>;
}) {
  const params = await searchParams;
  const user = await requireChatGPTUser('/minha-colecao');
  const snapshot = await getCollectionSnapshot(user);
  const blockedPet = params.bloqueado ? petById[params.bloqueado] ?? null : null;

  return (
    <CollectionClient
      userName={user.name ?? user.email.split('@')[0]}
      initialSnapshot={snapshot}
      blockedPetName={blockedPet?.name ?? null}
    />
  );
}
