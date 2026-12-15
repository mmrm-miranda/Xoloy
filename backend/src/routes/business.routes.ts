import { Router } from 'express';
import { z } from 'zod';
import { query } from '../db.js';
import { HttpError, notFound } from '../lib/errors.js';
import { requireAuth } from '../middleware/auth.js';

const router = Router();
const id = z.string().uuid();

// Protegido: finanzas de la empresa (ventas, pedidos) no son públicas.
// Mismo límite que /pos/cobrar: confirma quién es, no que sea dueño de la
// empresa (pendiente de la tabla usuarios↔empresas).
router.get('/empresas/:empresaId/finanzas', requireAuth, async (req, res) => {
  const empresaId = id.parse(req.params.empresaId);
  const company = await query('SELECT id FROM empresas WHERE id=$1', [empresaId]); if (!company.rowCount) return notFound(res);
  const [summary, transactions] = await Promise.all([
    query(`SELECT
      COALESCE(SUM(total_mxn) FILTER (WHERE pagado_en >= date_trunc('day', NOW())),0) AS ventas_hoy_mxn,
      COALESCE(SUM(total_mxn),0) AS ventas_acumuladas_mxn,
      COUNT(*) AS pedidos_pagados,
      COALESCE(SUM(total_mxn) FILTER (WHERE origen='web'),0) AS web_mxn,
      COALESCE(SUM(total_mxn) FILTER (WHERE origen='pos'),0) AS pos_mxn
      FROM pedidos WHERE empresa_id=$1 AND estado='pagado'`, [empresaId]),
    query(`SELECT id,origen,total_mxn,num_ref,transaction_id,pagado_en,items_json FROM pedidos WHERE empresa_id=$1 AND estado='pagado' ORDER BY pagado_en DESC LIMIT 100`, [empresaId]),
  ]);
  res.json({ ...summary.rows[0], transacciones: transactions.rows });
});

router.post('/empresas/:empresaId/resenas', async (req, res) => {
  const empresaId = id.parse(req.params.empresaId);
  const body = z.object({ pedidoId: z.string().uuid(), nombreCliente: z.string().min(2).max(120), calificacion: z.coerce.number().int().min(1).max(5), comentario: z.string().min(2).max(1000) }).parse(req.body);
  const order = await query('SELECT id FROM pedidos WHERE id=$1 AND empresa_id=$2 AND estado=\'pagado\'', [body.pedidoId, empresaId]);
  if (!order.rowCount) throw new HttpError(400, 'El pedido no existe, no pertenece a la empresa o aún no ha sido pagado');
  const result = await query(`INSERT INTO resenas (empresa_id,pedido_id,nombre_cliente,calificacion,comentario,verificada_con_pago) VALUES ($1,$2,$3,$4,$5,true) ON CONFLICT (pedido_id) DO NOTHING RETURNING *`, [empresaId, body.pedidoId, body.nombreCliente, body.calificacion, body.comentario]);
  if (!result.rowCount) throw new HttpError(409, 'Este pedido ya tiene una reseña');
  res.status(201).json(result.rows[0]);
});

export default router;
