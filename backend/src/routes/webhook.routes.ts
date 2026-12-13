import express, { Router } from 'express';
import { pool } from '../db.js';
import { HttpError } from '../lib/errors.js';
import { validWebhookSignature } from '../services/pey.service.js';

const router = Router();

router.post('/webhooks/pey', express.raw({ type: 'application/json', limit: '1mb' }), async (req, res) => {
  const raw = req.body as Buffer;
  const signature = req.header('webhook-signature') ?? req.header('x-pey-signature') ?? undefined;
  if (!validWebhookSignature(raw, signature)) throw new HttpError(401, 'Firma de webhook inválida');
  let event: any;
  try { event = JSON.parse(raw.toString('utf8')); } catch { throw new HttpError(400, 'JSON de webhook inválido'); }
  const data = event.data ?? event;
  const eventType = event.type ?? event.event ?? data.type;
  if (eventType && eventType !== 'codi.qr.payment_received') return res.status(202).json({ ignored: true });
  const codiQrId = data.codiQrId ?? data.codi_qr_id ?? data.qrId;
  const transactionId = data.transactionId ?? data.transaction_id ?? data.id;
  if (!codiQrId || !transactionId) throw new HttpError(400, 'El webhook no incluye codiQrId o transactionId');
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const payment = await client.query<any>('SELECT * FROM pagos_codi WHERE codi_qr_id=$1 FOR UPDATE', [codiQrId]);
    if (!payment.rowCount) throw new HttpError(404, 'QR de CoDi no encontrado');
    const row = payment.rows[0];
    if (row.estado === 'pagado') {
      if (row.transaction_id !== transactionId) throw new HttpError(409, 'El QR ya está asociado a otra transacción');
      await client.query('COMMIT'); return res.json({ ok: true, duplicate: true });
    }
    const amount = Number(data.amount ?? data.monto ?? row.monto_mxn);
    if (Math.abs(amount - Number(row.monto_mxn)) > 0.009) throw new HttpError(400, 'El monto del webhook no coincide con el pedido');
    await client.query(`UPDATE pagos_codi SET transaction_id=$1, estado='pagado', raw_webhook_payload=$2::jsonb WHERE id=$3`, [transactionId, JSON.stringify(event), row.id]);
    await client.query(`UPDATE pedidos SET estado='pagado', transaction_id=$1, pagado_en=NOW() WHERE id=$2 AND estado <> 'pagado'`, [transactionId, row.pedido_id]);
    await client.query('COMMIT');
    res.json({ ok: true, pedidoId: row.pedido_id });
  } catch (error) {
    await client.query('ROLLBACK'); throw error;
  } finally { client.release(); }
});

export default router;
