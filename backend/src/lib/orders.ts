import { query } from '../db.js';
import { HttpError } from './errors.js';

export type OrderItemInput = { productoId?: string; nombre?: string; cantidad: number; precioUnitario?: number };

export async function pricedItems(empresaId: string, items: OrderItemInput[], allowFreeAmount = false) {
  if (!items.length) throw new HttpError(400, 'El pedido requiere al menos un artículo');
  const ids = items.flatMap((item) => item.productoId ? [item.productoId] : []);
  const products = ids.length ? await query<{ id: string; nombre: string; precio_mxn: string }>(
    'SELECT id, nombre, precio_mxn FROM productos WHERE empresa_id = $1 AND disponible = true AND id = ANY($2::uuid[])', [empresaId, ids],
  ) : { rows: [] };
  const catalog = new Map(products.rows.map((product) => [product.id, product]));
  return items.map((item) => {
    if (!Number.isInteger(item.cantidad) || item.cantidad < 1) throw new HttpError(400, 'La cantidad debe ser un entero positivo');
    const product = item.productoId ? catalog.get(item.productoId) : undefined;
    if (item.productoId && !product) throw new HttpError(400, 'Hay un producto inexistente o no disponible');
    if (!product && (!allowFreeAmount || !item.nombre || !item.precioUnitario || item.precioUnitario <= 0)) {
      throw new HttpError(400, 'El cobro libre requiere nombre y precioUnitario positivo');
    }
    const unit = product ? Number(product.precio_mxn) : Number(item.precioUnitario);
    return { productoId: product?.id ?? null, nombre: product?.nombre ?? item.nombre, cantidad: item.cantidad, precioUnitario: unit, subtotal: Number((unit * item.cantidad).toFixed(2)) };
  });
}

export async function createOrder(empresaId: string, origen: 'web' | 'pos', items: OrderItemInput[], allowFreeAmount = false) {
  const normalized = await pricedItems(empresaId, items, allowFreeAmount);
  const total = Number(normalized.reduce((sum, item) => sum + item.subtotal, 0).toFixed(2));
  const result = await query<{ id: string; total_mxn: string }>(
    `INSERT INTO pedidos (empresa_id, origen, items_json, total_mxn, estado)
     VALUES ($1, $2, $3::jsonb, $4, 'pendiente_pago') RETURNING id, total_mxn`,
    [empresaId, origen, JSON.stringify(normalized), total],
  );
  return { ...result.rows[0], items: normalized };
}
