import { env } from 'cloudflare:workers';
import { notFound } from 'next/navigation';
import { requireChatGPTUser } from '@/app/chatgpt-auth';

export const dynamic = 'force-dynamic';

type SummaryRow = { total_downloads: number; unique_users: number };
type ItemRow = { item_id: string; filename: string; downloads: number; unique_users: number };
type PersonRow = { user_email: string; downloads: number; last_download: number };
type EventRow = { user_email: string; item_id: string; downloaded_at: number };

function formatDate(value: number) {
  return new Intl.DateTimeFormat('pt-BR', {
    dateStyle: 'short',
    timeStyle: 'short',
    timeZone: 'America/Sao_Paulo',
  }).format(new Date(value));
}

export default async function DownloadAdminPage() {
  const user = await requireChatGPTUser('/admin/downloads');
  if (!env.DOWNLOAD_ADMIN_EMAIL || user.email.toLowerCase() !== env.DOWNLOAD_ADMIN_EMAIL.toLowerCase()) {
    notFound();
  }

  const [summaryResult, itemsResult, peopleResult, eventsResult] = await Promise.all([
    env.DB.prepare(
      'SELECT COUNT(*) AS total_downloads, COUNT(DISTINCT user_id) AS unique_users FROM download_events',
    ).first<SummaryRow>(),
    env.DB.prepare(
      `SELECT item_id, filename, COUNT(*) AS downloads, COUNT(DISTINCT user_id) AS unique_users
       FROM download_events GROUP BY item_id, filename ORDER BY downloads DESC, item_id`,
    ).all<ItemRow>(),
    env.DB.prepare(
      `SELECT user_email, COUNT(*) AS downloads, MAX(downloaded_at) AS last_download
       FROM download_events GROUP BY user_id, user_email ORDER BY last_download DESC`,
    ).all<PersonRow>(),
    env.DB.prepare(
      `SELECT user_email, item_id, downloaded_at
       FROM download_events ORDER BY downloaded_at DESC LIMIT 100`,
    ).all<EventRow>(),
  ]);

  const summary = summaryResult ?? { total_downloads: 0, unique_users: 0 };

  return (
    <main className="admin-page">
      {/* eslint-disable-next-line @next/next/no-html-link-for-pages */}
      <a className="admin-back" href="/">← Bichos do Brasil</a>
      <p className="eyebrow">Painel privado</p>
      <h1>Downloads</h1>

      <section className="admin-summary" aria-label="Resumo dos downloads">
        <article><strong>{summary.total_downloads}</strong><span>downloads</span></article>
        <article><strong>{summary.unique_users}</strong><span>pessoas</span></article>
      </section>

      <section className="admin-section">
        <h2>Por bichinho</h2>
        <div className="admin-table-wrap">
          <table>
            <thead><tr><th>Item</th><th>Downloads</th><th>Pessoas</th></tr></thead>
            <tbody>
              {itemsResult.results.map((row) => (
                <tr key={row.item_id}><td>{row.filename}</td><td>{row.downloads}</td><td>{row.unique_users}</td></tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      <section className="admin-section">
        <h2>Por pessoa</h2>
        <div className="admin-table-wrap">
          <table>
            <thead><tr><th>Pessoa</th><th>Downloads</th><th>Último download</th></tr></thead>
            <tbody>
              {peopleResult.results.map((row) => (
                <tr key={row.user_email}><td>{row.user_email}</td><td>{row.downloads}</td><td>{formatDate(row.last_download)}</td></tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      <section className="admin-section">
        <h2>Últimos eventos</h2>
        <div className="admin-table-wrap">
          <table>
            <thead><tr><th>Quando</th><th>Pessoa</th><th>Item</th></tr></thead>
            <tbody>
              {eventsResult.results.map((row, index) => (
                <tr key={`${row.user_email}-${row.downloaded_at}-${index}`}>
                  <td>{formatDate(row.downloaded_at)}</td><td>{row.user_email}</td><td>{row.item_id}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>
    </main>
  );
}
