import { headers } from 'next/headers';
import { redirect } from 'next/navigation';

export type ChatGPTUser = {
  id: string;
  email: string;
  name?: string;
};

export async function getChatGPTUser(): Promise<ChatGPTUser | null> {
  const headerStore = await headers();
  const id = headerStore.get('oai-authenticated-user-id');
  const email = headerStore.get('oai-authenticated-user-email');
  if (!id || !email) return null;

  const encodedName = headerStore.get('oai-authenticated-user-full-name');
  const encoding = headerStore.get('oai-authenticated-user-full-name-encoding');
  const name = encodedName && encoding === 'percent-encoded-utf-8'
    ? decodeURIComponent(encodedName)
    : undefined;

  return { id, email, name };
}

export async function requireChatGPTUser(returnTo = '/'): Promise<ChatGPTUser> {
  const user = await getChatGPTUser();
  if (!user) redirect(chatGPTSignInPath(returnTo));
  return user;
}

export function chatGPTSignInPath(returnTo = '/'): string {
  return `/signin-with-chatgpt?return_to=${encodeURIComponent(returnTo)}`;
}

export function chatGPTSignOutPath(returnTo = '/'): string {
  return `/signout-with-chatgpt?return_to=${encodeURIComponent(returnTo)}`;
}
