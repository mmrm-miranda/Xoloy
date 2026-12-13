import crypto from 'node:crypto';
import { config } from '../config.js';
import { HttpError } from '../lib/errors.js';

export type PeyQr = { codiQrId: string; qr: unknown; expiresAt?: string };

export async function createPeyQr(input: { amount: number; concept: string; numRef: string }) : Promise<PeyQr> {
  const response = await fetch(`${config.peyApiUrl}/codi/qr`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${config.peyApiKey}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ amount: input.amount, concept: input.concept, expiration: 900, numRef: input.numRef }),
  });
  const body = await response.json().catch(() => ({}));
  if (!response.ok) throw new HttpError(502, `Pey rechazó el QR: ${body.message ?? response.statusText}`);
  const codiQrId = body.codiQrId ?? body.id ?? body.data?.codiQrId ?? body.data?.id;
  if (!codiQrId) throw new HttpError(502, 'Pey no devolvió el identificador del QR');
  return { codiQrId, qr: body.qr ?? body.qrData ?? body.data?.qr ?? body, expiresAt: body.expiresAt ?? body.data?.expiresAt };
}

export function validWebhookSignature(rawBody: Buffer, signature?: string) {
  if (!config.peyWebhookSecret) return true;
  if (!signature) return false;
  const expected = crypto.createHmac('sha256', config.peyWebhookSecret).update(rawBody).digest('hex');
  const received = signature.replace(/^sha256=/, '');
  return received.length === expected.length && crypto.timingSafeEqual(Buffer.from(received), Buffer.from(expected));
}
