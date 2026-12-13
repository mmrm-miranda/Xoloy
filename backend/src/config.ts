import dotenv from 'dotenv';
import { fileURLToPath } from 'node:url';
import { dirname, resolve } from 'node:path';

const currentDir = dirname(fileURLToPath(import.meta.url));
// El backend puede usar el .env compartido de la raíz del monorepo.
dotenv.config({ path: resolve(currentDir, '../../.env') });
dotenv.config();

const required = (name: string, fallback?: string) => {
  const value = process.env[name] ?? fallback;
  if (!value) throw new Error(`Falta la variable de entorno ${name}`);
  return value;
};

const databaseUrlFromParts = () => {
  if (process.env.DATABASE_URL) return process.env.DATABASE_URL;
  const hostWithOptionalPort = required('SUPABASE_DB_HOST').replace(/^postgres(?:ql)?:\/\//, '').replace(/\/.*/, '');
  const hostPortMatch = hostWithOptionalPort.match(/^(.*):(\d+)$/);
  const hostname = hostPortMatch?.[1] ?? hostWithOptionalPort;
  const port = process.env.SUPABASE_DB_PORT ?? hostPortMatch?.[2] ?? '5432';
  // URL asigna y codifica usuario/contraseña correctamente, incluso si incluyen @, # o espacios.
  const url = new URL('postgresql://localhost/postgres');
  url.username = required('SUPABASE_DB_USER');
  url.password = required('SUPABASE_DB_PASSWORD');
  url.hostname = hostname;
  url.port = port;
  // Si se proporcionó un host malformado, usa el host directo derivado del proyecto Supabase.
  if (url.hostname === 'localhost' && hostname !== 'localhost' && process.env.SUPABASE_URL) {
    const projectHost = new URL(process.env.SUPABASE_URL).hostname;
    url.hostname = `db.${projectHost}`;
  }
  url.pathname = `/${process.env.SUPABASE_DB_NAME ?? 'postgres'}`;
  return url.toString();
};

export const config = {
  port: Number(process.env.PORT ?? 8080),
  databaseUrl: databaseUrlFromParts(),
  frontendOrigin: process.env.FRONTEND_ORIGIN ?? '*',
  peyApiKey: required('PEY_API_KEY'),
  peyApiUrl: process.env.PEY_API_URL ?? 'https://api.pey.mx',
  peyWebhookSecret: process.env.PEY_WEBHOOK_SECRET ?? '',
};
