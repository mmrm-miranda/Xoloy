import { Router } from 'express';
import { z } from 'zod';
import { query } from '../db.js';
import { HttpError, notFound } from '../lib/errors.js';

const router = Router();
const id = z.string().uuid();
const productInput = z.object({ categoriaId: z.string().uuid(), nombre: z.string().min(2).max(120), descripcion: z.string().max(1000).default(''), precioMxn: z.coerce.number().positive(), disponible: z.boolean().optional(), ordenVisual: z.coerce.number().int().min(0).optional(), stock: z.coerce.number().int().min(0).optional(), costoMxn: z.coerce.number().min(0).optional() });

router.get('/empresas', async (req, res) => {
  const search = String(req.query.busqueda ?? '').trim();
  const category = String(req.query.categoria ?? '').trim();
  const lat = req.query.latitud ? Number(req.query.latitud) : null;
  const lng = req.query.longitud ? Number(req.query.longitud) : null;
  const radius = Math.min(Number(req.query.radioKm ?? 20), 100);
  if ((lat === null) !== (lng === null) || (lat !== null && (!Number.isFinite(lat) || !Number.isFinite(lng!)))) throw new HttpError(400, 'latitud y longitud deben ser válidas');
  const result = await query(
    `SELECT e.*, CASE WHEN $3::float IS NULL THEN NULL ELSE
      6371 * acos(least(1, greatest(-1, cos(radians($3)) * cos(radians(e.latitud)) * cos(radians(e.longitud) - radians($4)) + sin(radians($3)) * sin(radians(e.latitud))))) END AS distancia_km
     FROM empresas e
     WHERE ($1 = '' OR e.nombre ILIKE '%' || $1 || '%' OR e.descripcion ILIKE '%' || $1 || '%')
       AND ($2 = '' OR e.categoria_principal ILIKE $2)
     ORDER BY distancia_km NULLS LAST, e.nombre`, [search, category, lat, lng],
  );
  const rows = lat === null ? result.rows : result.rows.filter((row: any) => Number(row.distancia_km) <= radius);
  res.json(rows);
});

router.get('/empresas/:empresaId', async (req, res) => {
  const empresaId = id.parse(req.params.empresaId);
  const company = await query('SELECT * FROM empresas WHERE id = $1', [empresaId]);
  if (!company.rowCount) return notFound(res);
  const [categorias, productos, resenas] = await Promise.all([
    query('SELECT * FROM categorias WHERE empresa_id = $1 ORDER BY orden_visual, nombre', [empresaId]),
    query('SELECT * FROM productos WHERE empresa_id = $1 AND disponible = true ORDER BY orden_visual, nombre', [empresaId]),
    query('SELECT * FROM resenas WHERE empresa_id = $1 AND verificada_con_pago = true ORDER BY creada_en DESC', [empresaId]),
  ]);
  res.json({ ...company.rows[0], categorias: categorias.rows, productos: productos.rows, resenas: resenas.rows });
});

router.get('/empresas/:empresaId/productos', async (req, res) => {
  const empresaId = id.parse(req.params.empresaId);
  const result = await query('SELECT * FROM productos WHERE empresa_id = $1 ORDER BY orden_visual, nombre', [empresaId]);
  res.json(result.rows);
});

router.post('/empresas/:empresaId/categorias', async (req, res) => {
  const empresaId = id.parse(req.params.empresaId);
  const body = z.object({ nombre: z.string().min(2).max(80), ordenVisual: z.coerce.number().int().min(0).optional() }).parse(req.body);
  const result = await query('INSERT INTO categorias (empresa_id, nombre, orden_visual) VALUES ($1,$2,COALESCE($3,(SELECT COALESCE(MAX(orden_visual),0)+1 FROM categorias WHERE empresa_id=$1))) RETURNING *', [empresaId, body.nombre, body.ordenVisual ?? null]);
  res.status(201).json(result.rows[0]);
});

router.patch('/empresas/:empresaId/categorias/reordenar', async (req, res) => {
  const empresaId = id.parse(req.params.empresaId);
  const body = z.object({ categorias: z.array(z.object({ id: z.string().uuid(), ordenVisual: z.coerce.number().int().min(0) })).min(1) }).parse(req.body);
  await Promise.all(body.categorias.map((category) => query('UPDATE categorias SET orden_visual=$1 WHERE id=$2 AND empresa_id=$3', [category.ordenVisual, category.id, empresaId])));
  res.status(204).end();
});

router.post('/empresas/:empresaId/productos', async (req, res) => {
  const empresaId = id.parse(req.params.empresaId); const body = productInput.parse(req.body);
  const result = await query('INSERT INTO productos (empresa_id,categoria_id,nombre,descripcion,precio_mxn,disponible,orden_visual,stock,costo_mxn) VALUES ($1,$2,$3,$4,$5,$6,COALESCE($7,0),COALESCE($8,0),$9) RETURNING *', [empresaId, body.categoriaId, body.nombre, body.descripcion, body.precioMxn, body.disponible ?? true, body.ordenVisual ?? null, body.stock ?? null, body.costoMxn ?? null]);
  res.status(201).json(result.rows[0]);
});

router.patch('/empresas/:empresaId/productos/:productoId', async (req, res) => {
  const empresaId = id.parse(req.params.empresaId); const productoId = id.parse(req.params.productoId);
  const body = productInput.partial().parse(req.body);
  const columns: Record<string, string> = { categoriaId: 'categoria_id', nombre: 'nombre', descripcion: 'descripcion', precioMxn: 'precio_mxn', disponible: 'disponible', ordenVisual: 'orden_visual', stock: 'stock', costoMxn: 'costo_mxn' };
  const fields = Object.entries(body).map(([key], index) => `${columns[key]} = $${index + 1}`);
  if (!fields.length) throw new HttpError(400, 'No hay cambios');
  const result = await query(`UPDATE productos SET ${fields.join(', ')} WHERE id=$${fields.length + 1} AND empresa_id=$${fields.length + 2} RETURNING *`, [...Object.values(body), productoId, empresaId]);
  if (!result.rowCount) return notFound(res); res.json(result.rows[0]);
});

export default router;
