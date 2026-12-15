import type { NextFunction, Request, Response } from 'express';
import { createRemoteJWKSet, jwtVerify } from 'jose';
import { config } from '../config.js';
import { HttpError } from '../lib/errors.js';

export interface AuthUser {
  /** `sub` del JWT de Supabase: el id del usuario en auth.users. */
  sub: string;
  email?: string;
}

declare global {
  // eslint-disable-next-line @typescript-eslint/no-namespace
  namespace Express {
    interface Request {
      user?: AuthUser;
    }
  }
}

// Se crea una sola vez (singleton) y cachea las claves públicas de Supabase
// internamente; no hay que pedirlas de nuevo en cada request.
let jwks: ReturnType<typeof createRemoteJWKSet> | undefined;

function getJwks() {
  if (!config.supabaseJwksUrl) {
    throw new HttpError(500, 'SUPABASE_JWKS_URL no está configurada en el backend');
  }
  jwks ??= createRemoteJWKSet(new URL(config.supabaseJwksUrl));
  return jwks;
}

/**
 * Verifica el JWT de Supabase Auth del header `Authorization: Bearer <token>`
 * contra el JWKS del proyecto y adjunta `req.user`. Responde 401 si falta,
 * está mal formado o no es válido.
 *
 * Solo confirma QUIÉN es el usuario (autenticación). NO valida que ese
 * usuario tenga permiso sobre el recurso pedido (p. ej. que sea dueño de la
 * empresa en `/empresas/:empresaId/finanzas`) — eso necesita una tabla que
 * relacione usuarios de auth.users con empresas, que todavía no existe
 * (pendiente de la fase de autenticación con roles user/tienda).
 */
export async function requireAuth(req: Request, _res: Response, next: NextFunction) {
  const header = req.headers.authorization;
  if (!header?.startsWith('Bearer ')) {
    throw new HttpError(401, 'Falta el token de autenticación');
  }

  const token = header.slice('Bearer '.length);
  let payload;
  try {
    ({ payload } = await jwtVerify(token, getJwks()));
  } catch {
    throw new HttpError(401, 'Token inválido o expirado');
  }

  if (typeof payload.sub !== 'string') {
    throw new HttpError(401, 'Token sin usuario válido');
  }

  req.user = {
    sub: payload.sub,
    email: typeof payload.email === 'string' ? payload.email : undefined,
  };
  next();
}
