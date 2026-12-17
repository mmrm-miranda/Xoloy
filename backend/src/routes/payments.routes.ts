import { Router } from 'express';
import { z } from 'zod';
import { query } from '../db.js';
import { createOrder, type OrderItemInput } from '../lib/orders.js';
import { HttpError, notFound } from '../lib/errors.js';
import { requireAuth } from '../middleware/auth.js';
import { createPeyQr } from '../services/pey.service.js';

const router = Router();
const item = z.object({ productoId: z.string().uuid().optional(), nombre: z.string().min(1).max(120).optional(), cantidad: z.coerce.number().int().min(1), precioUnitario: z.coerce.number().positive().optional() });
const paymentInput = z.object({ pedidoId: z.string().uuid().optional(), empresaId: z.string().uuid().optional(), items: z.array(item).min(1).optional(), concepto: z.string().max(120).optional(), origen: z.enum(['web', 'pos']).default('web') }).superRefine((value, ctx) => { if (!value.pedidoId && (!value.empresaId || !value.items)) ctx.addIssue({ code: 'custom', message: 'Envía pedidoId o empresaId e items' }); });

export async function generateQr(input: z.infer<typeof paymentInput>) {
  let order: { id: string; empresa_id: string; total_mxn: string; estado: string; num_ref: string | null };
  if (input.pedidoId) {
    const result = await query<typeof order>('SELECT id,empresa_id,total_mxn,estado,num_ref FROM pedidos WHERE id=$1', [input.pedidoId]);
    if (!result.rowCount) throw new HttpError(404, 'Pedido no encontrado'); order = result.rows[0];
  } else {
    const created = await createOrder(input.empresaId!, input.origen, input.items as OrderItemInput[], input.origen === 'pos');
    order = { id: created.id, empresa_id: input.empresaId!, total_mxn: created.total_mxn, estado: 'pendiente_pago', num_ref: null };
  }
  if (order.estado === 'pagado') throw new HttpError(409, 'Este pedido ya fue pagado');
  const numRef = order.num_ref ?? `XOL-${Date.now()}-${order.id.slice(0, 8)}`;
  const concept = input.concepto ?? `Pago Xolore ${numRef}`;
  const pey = await createPeyQr({ amount: Number(order.total_mxn), concept, numRef });
  await query(`UPDATE pedidos SET num_ref=$1,codi_qr_id=$2,estado='pendiente_pago' WHERE id=$3`, [numRef, pey.codiQrId, order.id]);
  await query(`INSERT INTO pagos_codi (pedido_id,empresa_id,codi_qr_id,monto_mxn,estado) VALUES ($1,$2,$3,$4,'pendiente') ON CONFLICT (codi_qr_id) DO UPDATE SET monto_mxn=EXCLUDED.monto_mxn`, [order.id, order.empresa_id, pey.codiQrId, order.total_mxn]);
  return { pedidoId: order.id, numRef, codiQrId: pey.codiQrId, qr: pey.qr, expiresAt: pey.expiresAt, montoMxn: Number(order.total_mxn), concepto: concept, estado: 'pendiente_pago' };
}

router.post('/pagos/qr', async (req, res) => res.status(201).json(await generateQr(paymentInput.parse(req.body))));

router.get('/pedidos/:pedidoId/estado', async (req, res) => {
  const pedidoId = z.string().uuid().parse(req.params.pedidoId);
  const result = await query('SELECT id,estado,total_mxn,num_ref,codi_qr_id,transaction_id,pagado_en FROM pedidos WHERE id=$1', [pedidoId]);
  if (!result.rowCount) return notFound(res); res.json(result.rows[0]);
});

// Ventas reales de un negocio para la sección "Ventas" del POS. Pública (no
// requireAuth) por la misma razón que el resto del catálogo: todavía no hay
// registro/auth real contra Supabase (ver DECISIONS.md, Pendientes conocidos).
router.get('/empresas/:empresaId/pedidos', async (req, res) => {
  const empresaId = z.string().uuid().parse(req.params.empresaId);
  const result = await query(
    'SELECT id,origen,total_mxn,estado,num_ref,creado_en,pagado_en FROM pedidos WHERE empresa_id=$1 ORDER BY creado_en DESC LIMIT 50',
    [empresaId],
  );
  res.json(result.rows);
});

// Protegido: solo un usuario autenticado puede cobrar desde el POS. Nota: por
// ahora solo confirma QUIÉN es (requireAuth), no que ese usuario sea dueño de
// `empresaId` — falta la tabla usuarios↔empresas (fase de auth con roles).
router.post('/pos/cobrar', requireAuth, async (req, res) => {
  const body = z.object({ empresaId: z.string().uuid(), items: z.array(item).min(1), concepto: z.string().max(120).optional() }).parse(req.body);
  res.status(201).json(await generateQr({ ...body, origen: 'pos' }));
});

export default router;
