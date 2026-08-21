export type DownloadItem = {
  id: string;
  kind: 'app' | 'pet';
  filename: string;
  storageKey: string;
  contentType: string;
};

const petIds = [
  'mobivara',
  'oncara',
  'tartaruna',
  'caramelo',
  'micolume',
  'tucanto',
  'sabiare',
  'jacaracu',
  'maracaja',
  'canastron',
  'serelepe',
];

const items: DownloadItem[] = [
  {
    id: 'app',
    kind: 'app',
    filename: 'bichos-do-brasil-macos.pkg',
    storageKey: 'downloads/bichos-do-brasil-macos.pkg',
    contentType: 'application/octet-stream',
  },
  ...petIds.map((id) => ({
    id,
    kind: 'pet' as const,
    filename: `${id}.bichinho`,
    storageKey: `bichinhos/${id}.bichinho`,
    contentType: 'application/x-bichinho',
  })),
];

export const downloadCatalog = Object.fromEntries(
  items.map((item) => [item.id, item]),
) as Record<string, DownloadItem>;

export function getDownloadItem(id: string): DownloadItem | null {
  return downloadCatalog[id] ?? null;
}
