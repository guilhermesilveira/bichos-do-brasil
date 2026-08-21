declare module 'cloudflare:workers' {
  namespace Cloudflare {
    interface Env {
      DB: D1Database;
      DOWNLOADS: R2Bucket;
      DOWNLOAD_ADMIN_USER_ID: string;
      SEED_DOWNLOAD_TOKEN?: string;
    }
  }
}

export {};
