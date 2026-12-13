import { Router } from 'express';
import { z } from 'zod';
import { query } from '../db.js';
import { notFound } from '../lib/errors.js';

const router = Router();
const requestBody = z.object({ mensaje: z.string().min(1).max(1000), carrito: z.array(z.object({ productoId: z.string().uuid(), cantidad: z.coerce.number().int().min(1) })).default([]) });

router.post('/empresas/:empresaId/asistente', async (req, res) => {
  const empresaId = z.string().uuid().parse(req.params.empresaId); const body = requestBody.parse(req.body);
  const [empresa, products] = await Promise.all([
    query<{ nombre: string }>('SELECT nombre FROM empresas WHERE id=$1', [empresaId]),
    query<{ id: string; nombre: string; precio_mxn: string; categoria: string }>('SELECT p.id,p.nombre,p.precio_mxn,c.nombre AS categoria FROM productos p JOIN categorias c ON c.id=p.categoria_id WHERE p.empresa_id=$1 AND p.disponible=true ORDER BY p.orden_visual,p.nombre', [empresaId]),
  ]);
  if (!empresa.rowCount) return notFound(res);
  const message = body.mensaje.toLocaleLowerCase('es-MX');
  const words = message.normalize('NFD').replace(/[\u0300-\u036f]/g, '').split(/[^a-z0-9]+/).filter((word) => word.length > 2);
  const selected = new Map(body.carrito.map((item) => [item.productoId, item.cantidad]));
  for (const product of products.rows) {
    const haystack = `${product.nombre} ${product.categoria}`.toLocaleLowerCase('es-MX');
    if (words.some((word) => haystack.includes(word))) selected.set(product.id, (selected.get(product.id) ?? 0) + 1);
  }
  const items = [...selected.entries()].flatMap(([productoId, cantidad]) => {
    const product = products.rows.find((candidate) => candidate.id === productoId);
    return product ? [{ productoId, nombre: product.nombre, cantidad, precioUnitario: Number(product.precio_mxn), subtotal: Number((Number(product.precio_mxn) * cantidad).toFixed(2)) }] : [];
  });
  const totalEstimado = Number(items.reduce((sum, item) => sum + item.subtotal, 0).toFixed(2));
  const reply = items.length
    ? `¡Listo! En ${empresa.rows[0].nombre} preparé una sugerencia por $${totalEstimado.toFixed(2)} MXN. Puedes ajustarla o continuar al pago.`
    : `Con gusto te ayudo. Tenemos ${products.rows.slice(0, 5).map((product) => `${product.nombre} ($${product.precio_mxn})`).join(', ')}. ¿Qué se te antoja?`;
  res.json({ respuesta: reply, itemsSugeridos: items, totalEstimado, catalogo: products.rows });
});

export default router;
