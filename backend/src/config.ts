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

// Variables opcionales: si faltan o están vacías se usa el valor por defecto
// (nunca lanzan al arrancar, a diferencia de required()).
const numero = (raw: string | undefined, fallback: number) => {
  if (raw === undefined || raw.trim() === '') return fallback;
  const value = Number(raw);
  return Number.isFinite(value) ? value : fallback;
};

const booleano = (raw: string | undefined) => raw === 'true' || raw === '1';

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
  // Opcional a propósito: solo hace falta en las rutas protegidas con
  // requireAuth. Sin ella el servidor arranca igual; esas rutas fallan con
  // 500 explícito en vez de tumbar el arranque completo.
  supabaseJwksUrl: process.env.SUPABASE_JWKS_URL ?? '',
  peyApiKey: required('PEY_API_KEY'),
  peyApiUrl: process.env.PEY_API_URL ?? 'https://api.pey.mx',
  peyWebhookSecret: process.env.PEY_WEBHOOK_SECRET ?? '',
  // Asistente Gemini: todas opcionales. Sin GEMINI_API_KEY el asistente queda apagado (503).
  geminiApiKey: process.env.GEMINI_API_KEY ?? '',
  geminiModel: process.env.GEMINI_MODEL ?? 'gemini-2.5-flash',
  geminiTimeoutMs: numero(process.env.GEMINI_TIMEOUT_MS, 15000),
  geminiLimitePorMinuto: numero(process.env.GEMINI_LIMITE_POR_MINUTO, 15),
  geminiLimiteDiarioIp: numero(process.env.GEMINI_LIMITE_DIARIO_IP, 300),
  geminiLimiteDiarioGlobal: numero(process.env.GEMINI_LIMITE_DIARIO_GLOBAL, 1000),
  trustProxy: booleano(process.env.TRUST_PROXY),
};
