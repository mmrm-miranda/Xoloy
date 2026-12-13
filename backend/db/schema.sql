CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE IF NOT EXISTS empresas (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  nombre TEXT NOT NULL,
  slug TEXT NOT NULL UNIQUE,
  categoria_principal TEXT NOT NULL,
  descripcion TEXT NOT NULL DEFAULT '',
  direccion TEXT NOT NULL DEFAULT '',
  latitud NUMERIC(10,7) NOT NULL,
  longitud NUMERIC(10,7) NOT NULL,
  horario TEXT NOT NULL DEFAULT '',
  datos_comprobante_fiscal_base JSONB NOT NULL DEFAULT '{}'::jsonb,
  creada_en TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT empresas_latitud_check CHECK (latitud BETWEEN -90 AND 90),
  CONSTRAINT empresas_longitud_check CHECK (longitud BETWEEN -180 AND 180)
);

CREATE TABLE IF NOT EXISTS categorias (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  empresa_id UUID NOT NULL REFERENCES empresas(id) ON DELETE CASCADE,
  nombre TEXT NOT NULL,
  orden_visual INTEGER NOT NULL DEFAULT 0 CHECK (orden_visual >= 0),
  UNIQUE (empresa_id, nombre)
);

CREATE TABLE IF NOT EXISTS productos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  empresa_id UUID NOT NULL REFERENCES empresas(id) ON DELETE CASCADE,
  categoria_id UUID NOT NULL REFERENCES categorias(id) ON DELETE RESTRICT,
  nombre TEXT NOT NULL,
  descripcion TEXT NOT NULL DEFAULT '',
  precio_mxn NUMERIC(12,2) NOT NULL CHECK (precio_mxn > 0),
  disponible BOOLEAN NOT NULL DEFAULT true,
  orden_visual INTEGER NOT NULL DEFAULT 0 CHECK (orden_visual >= 0),
  UNIQUE (empresa_id, nombre)
);

DO $$ BEGIN
  CREATE TYPE origen_pedido AS ENUM ('web', 'pos');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
DO $$ BEGIN
  CREATE TYPE estado_pedido AS ENUM ('pendiente_pago', 'pagado', 'cancelado', 'entregado');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;
CREATE TABLE IF NOT EXISTS pedidos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  empresa_id UUID NOT NULL REFERENCES empresas(id) ON DELETE RESTRICT,
  origen origen_pedido NOT NULL,
  items_json JSONB NOT NULL,
  total_mxn NUMERIC(12,2) NOT NULL CHECK (total_mxn > 0),
  estado estado_pedido NOT NULL DEFAULT 'pendiente_pago',
  num_ref TEXT UNIQUE,
  codi_qr_id TEXT UNIQUE,
  transaction_id TEXT UNIQUE,
  creado_en TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  pagado_en TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS pagos_codi (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  pedido_id UUID NOT NULL UNIQUE REFERENCES pedidos(id) ON DELETE RESTRICT,
  empresa_id UUID NOT NULL REFERENCES empresas(id) ON DELETE RESTRICT,
  codi_qr_id TEXT NOT NULL UNIQUE,
  transaction_id TEXT UNIQUE,
  monto_mxn NUMERIC(12,2) NOT NULL CHECK (monto_mxn > 0),
  estado TEXT NOT NULL CHECK (estado IN ('pendiente', 'pagado', 'fallido', 'expirado')),
  raw_webhook_payload JSONB,
  creado_en TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS resenas (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  empresa_id UUID NOT NULL REFERENCES empresas(id) ON DELETE CASCADE,
  pedido_id UUID NOT NULL UNIQUE REFERENCES pedidos(id) ON DELETE RESTRICT,
  nombre_cliente TEXT NOT NULL,
  calificacion SMALLINT NOT NULL CHECK (calificacion BETWEEN 1 AND 5),
  comentario TEXT NOT NULL,
  verificada_con_pago BOOLEAN NOT NULL DEFAULT false,
  creada_en TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS empresas_categoria_idx ON empresas(categoria_principal);
CREATE INDEX IF NOT EXISTS empresas_ubicacion_idx ON empresas(latitud, longitud);
CREATE INDEX IF NOT EXISTS categorias_empresa_orden_idx ON categorias(empresa_id, orden_visual);
CREATE INDEX IF NOT EXISTS productos_empresa_disponible_idx ON productos(empresa_id, disponible, orden_visual);
CREATE INDEX IF NOT EXISTS pedidos_empresa_estado_pagado_idx ON pedidos(empresa_id, estado, pagado_en DESC);
CREATE INDEX IF NOT EXISTS pagos_codi_qr_idx ON pagos_codi(codi_qr_id);
CREATE INDEX IF NOT EXISTS resenas_empresa_verificada_idx ON resenas(empresa_id, verificada_con_pago, creada_en DESC);

-- Demo pública: negocios y catálogo inmediatamente utilizables.
INSERT INTO empresas (nombre,slug,categoria_principal,descripcion,direccion,latitud,longitud,horario,datos_comprobante_fiscal_base) VALUES
 ('Café Xolo','cafe-xolo','Cafetería','Café de especialidad y pan recién horneado.','Roma Norte, CDMX',19.4192000,-99.1627000,'Lun-Dom 08:00-20:00','{"razonSocial":"Café Xolo"}'),
 ('Mercado La Milpa','mercado-la-milpa','Abarrotes','Productos locales para tu cocina diaria.','Condesa, CDMX',19.4111000,-99.1711000,'Lun-Sáb 09:00-21:00','{"razonSocial":"Mercado La Milpa"}'),
 ('Tacos del Barrio','tacos-del-barrio','Restaurante','Tacos al momento con recetas de barrio.','Juárez, CDMX',19.4290000,-99.1596000,'Mar-Dom 13:00-23:00','{"razonSocial":"Tacos del Barrio"}')
ON CONFLICT (slug) DO NOTHING;

INSERT INTO categorias (empresa_id,nombre,orden_visual)
SELECT e.id, x.nombre, x.orden FROM empresas e CROSS JOIN LATERAL (VALUES
 ('cafe-xolo','Cafés',1),('cafe-xolo','Pan dulce',2),('mercado-la-milpa','Frutas y verduras',1),('mercado-la-milpa','Despensa',2),('tacos-del-barrio','Tacos',1),('tacos-del-barrio','Bebidas',2)
) AS x(slug,nombre,orden) WHERE e.slug=x.slug ON CONFLICT (empresa_id,nombre) DO NOTHING;

INSERT INTO productos (empresa_id,categoria_id,nombre,descripcion,precio_mxn,orden_visual)
SELECT e.id,c.id,x.nombre,x.descripcion,x.precio,x.orden FROM empresas e
JOIN categorias c ON c.empresa_id=e.id
CROSS JOIN LATERAL (VALUES
 ('cafe-xolo','Cafés','Latte de olla','Café con canela y piloncillo',55.00,1),
 ('cafe-xolo','Cafés','Americano','Café de especialidad',42.00,2),
 ('cafe-xolo','Pan dulce','Concha de vainilla','Horneada hoy',28.00,1),
 ('mercado-la-milpa','Frutas y verduras','Canasta de temporada','Selección de fruta local',95.00,1),
 ('mercado-la-milpa','Despensa','Miel de abeja','Frasco de 250 g',120.00,1),
 ('tacos-del-barrio','Tacos','Taco al pastor','Tortilla recién hecha',22.00,1),
 ('tacos-del-barrio','Tacos','Taco de setas','Opción vegetariana',28.00,2),
 ('tacos-del-barrio','Bebidas','Agua de jamaica','Vaso de 500 ml',25.00,1)
) AS x(slug,categoria,nombre,descripcion,precio,orden)
WHERE e.slug=x.slug AND c.nombre=x.categoria ON CONFLICT (empresa_id,nombre) DO NOTHING;

WITH cafe AS (SELECT id FROM empresas WHERE slug='cafe-xolo'), pedido AS (
 INSERT INTO pedidos (empresa_id,origen,items_json,total_mxn,estado,num_ref,codi_qr_id,transaction_id,pagado_en)
 SELECT id,'web','[{"nombre":"Latte de olla","cantidad":1,"precioUnitario":55}]',55,'pagado','SEED-CAFE-001','seed-cafe-qr-001','seed-cafe-tx-001',NOW() FROM cafe
 ON CONFLICT (num_ref) DO UPDATE SET num_ref=EXCLUDED.num_ref RETURNING id,empresa_id
)
INSERT INTO pagos_codi (pedido_id,empresa_id,codi_qr_id,transaction_id,monto_mxn,estado)
SELECT id,empresa_id,'seed-cafe-qr-001','seed-cafe-tx-001',55,'pagado' FROM pedido ON CONFLICT (codi_qr_id) DO NOTHING;

INSERT INTO resenas (empresa_id,pedido_id,nombre_cliente,calificacion,comentario,verificada_con_pago)
SELECT p.empresa_id,p.id,'María',5,'Muy rico y el cobro fue rápido.',true FROM pedidos p WHERE p.num_ref='SEED-CAFE-001'
ON CONFLICT (pedido_id) DO NOTHING;
