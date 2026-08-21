import { pets } from '@/app/pet-catalog';

export type DownloadItem = {
  id: string;
  kind: 'app' | 'pet';
  filename: string;
  storageKey: string;
  contentType: string;
};

const items: DownloadItem[] = [
  {
    id: 'app',
    kind: 'app',
    filename: 'bichos-do-brasil-macos.pkg',
    storageKey: 'downloads/bichos-do-brasil-macos.pkg',
    contentType: 'application/octet-stream',
  },
  ...pets.map((pet) => ({
    id: pet.id,
    kind: 'pet' as const,
    filename: `${pet.id}.bichinho`,
    storageKey: `bichinhos/${pet.id}.bichinho`,
    contentType: 'application/x-bichinho',
  })),
];

export const downloadCatalog = Object.fromEntries(
  items.map((item) => [item.id, item]),
) as Record<string, DownloadItem>;

export function getDownloadItem(id: string): DownloadItem | null {
  return downloadCatalog[id] ?? null;
}
