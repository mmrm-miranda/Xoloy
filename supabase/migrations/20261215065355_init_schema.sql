-- Esquema inicial de Xoloy, basado en backend/db/schema.sql.
-- Agrega, respecto al original: RLS habilitado en todas las tablas y
-- políticas de lectura pública para el catálogo (empresas/categorias/
-- productos) y las reseñas. Pedidos y pagos_codi quedan SIN política de
-- lectura/escritura pública a propósito: son datos sensibles (dinero) y
-- deben pasar por el backend (service role) o por reglas de auth que se
-- agregarán en la fase de autenticación.

create extension if not exists pgcrypto;

create table if not exists empresas (
  id uuid primary key default gen_random_uuid(),
  nombre text not null,
  slug text not null unique,
  categoria_principal text not null,
  descripcion text not null default '',
  direccion text not null default '',
  latitud numeric(10,7) not null,
  longitud numeric(10,7) not null,
  horario text not null default '',
  datos_comprobante_fiscal_base jsonb not null default '{}'::jsonb,
  creada_en timestamptz not null default now(),
  constraint empresas_latitud_check check (latitud between -90 and 90),
  constraint empresas_longitud_check check (longitud between -180 and 180)
);

create table if not exists categorias (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references empresas(id) on delete cascade,
  nombre text not null,
  orden_visual integer not null default 0 check (orden_visual >= 0),
  unique (empresa_id, nombre)
);

create table if not exists productos (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references empresas(id) on delete cascade,
  categoria_id uuid not null references categorias(id) on delete restrict,
  nombre text not null,
  descripcion text not null default '',
  precio_mxn numeric(12,2) not null check (precio_mxn > 0),
  disponible boolean not null default true,
  orden_visual integer not null default 0 check (orden_visual >= 0),
  unique (empresa_id, nombre)
);

do $$ begin
  create type origen_pedido as enum ('web', 'pos');
exception when duplicate_object then null;
end $$;
do $$ begin
  create type estado_pedido as enum ('pendiente_pago', 'pagado', 'cancelado', 'entregado');
exception when duplicate_object then null;
end $$;

create table if not exists pedidos (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references empresas(id) on delete restrict,
  origen origen_pedido not null,
  items_json jsonb not null,
  total_mxn numeric(12,2) not null check (total_mxn > 0),
  estado estado_pedido not null default 'pendiente_pago',
  num_ref text unique,
  codi_qr_id text unique,
  transaction_id text unique,
  creado_en timestamptz not null default now(),
  pagado_en timestamptz
);

create table if not exists pagos_codi (
  id uuid primary key default gen_random_uuid(),
  pedido_id uuid not null unique references pedidos(id) on delete restrict,
  empresa_id uuid not null references empresas(id) on delete restrict,
  codi_qr_id text not null unique,
  transaction_id text unique,
  monto_mxn numeric(12,2) not null check (monto_mxn > 0),
  estado text not null check (estado in ('pendiente', 'pagado', 'fallido', 'expirado')),
  raw_webhook_payload jsonb,
  creado_en timestamptz not null default now()
);

create table if not exists resenas (
  id uuid primary key default gen_random_uuid(),
  empresa_id uuid not null references empresas(id) on delete cascade,
  pedido_id uuid not null unique references pedidos(id) on delete restrict,
  nombre_cliente text not null,
  calificacion smallint not null check (calificacion between 1 and 5),
  comentario text not null,
  verificada_con_pago boolean not null default false,
  creada_en timestamptz not null default now()
);

create index if not exists empresas_categoria_idx on empresas(categoria_principal);
create index if not exists empresas_ubicacion_idx on empresas(latitud, longitud);
create index if not exists categorias_empresa_orden_idx on categorias(empresa_id, orden_visual);
create index if not exists productos_empresa_disponible_idx on productos(empresa_id, disponible, orden_visual);
create index if not exists pedidos_empresa_estado_pagado_idx on pedidos(empresa_id, estado, pagado_en desc);
create index if not exists pagos_codi_qr_idx on pagos_codi(codi_qr_id);
create index if not exists resenas_empresa_verificada_idx on resenas(empresa_id, verificada_con_pago, creada_en desc);

-- ── Row Level Security ──────────────────────────────────────────────────
alter table empresas enable row level security;
alter table categorias enable row level security;
alter table productos enable row level security;
alter table pedidos enable row level security;
alter table pagos_codi enable row level security;
alter table resenas enable row level security;

-- Catálogo público: cualquiera (con o sin sesión) puede leer negocios,
-- categorías y productos. Sin política de escritura: solo se escribe desde
-- el backend (service role) o con políticas de auth que se agreguen después.
create policy "catalogo_empresas_lectura_publica"
  on empresas for select
  to anon, authenticated
  using (true);

create policy "catalogo_categorias_lectura_publica"
  on categorias for select
  to anon, authenticated
  using (true);

create policy "catalogo_productos_lectura_publica"
  on productos for select
  to anon, authenticated
  using (true);

-- Reseñas: lectura pública (son contenido de cara al público en la app),
-- igual sin escritura directa desde el cliente todavía.
create policy "resenas_lectura_publica"
  on resenas for select
  to anon, authenticated
  using (true);

-- pedidos y pagos_codi quedan con RLS habilitado y SIN políticas: nadie
-- puede leer ni escribir vía la anon/publishable key hasta que se diseñen
-- las reglas de auth (fase 4) o se use el service role desde el backend.

-- ── Demo pública: negocios y catálogo inmediatamente utilizables ─────────
-- Mismos datos de ejemplo que backend/db/schema.sql, para probar la app
-- con datos reales de Supabase en vez de los arrays fijos actuales.
insert into empresas (nombre,slug,categoria_principal,descripcion,direccion,latitud,longitud,horario,datos_comprobante_fiscal_base) values
 ('Café Xolo','cafe-xolo','Cafetería','Café de especialidad y pan recién horneado.','Roma Norte, CDMX',19.4192000,-99.1627000,'Lun-Dom 08:00-20:00','{"razonSocial":"Café Xolo"}'),
 ('Mercado La Milpa','mercado-la-milpa','Abarrotes','Productos locales para tu cocina diaria.','Condesa, CDMX',19.4111000,-99.1711000,'Lun-Sáb 09:00-21:00','{"razonSocial":"Mercado La Milpa"}'),
 ('Tacos del Barrio','tacos-del-barrio','Restaurante','Tacos al momento con recetas de barrio.','Juárez, CDMX',19.4290000,-99.1596000,'Mar-Dom 13:00-23:00','{"razonSocial":"Tacos del Barrio"}')
on conflict (slug) do nothing;

insert into categorias (empresa_id,nombre,orden_visual)
select e.id, x.nombre, x.orden from empresas e cross join lateral (values
 ('cafe-xolo','Cafés',1),('cafe-xolo','Pan dulce',2),('mercado-la-milpa','Frutas y verduras',1),('mercado-la-milpa','Despensa',2),('tacos-del-barrio','Tacos',1),('tacos-del-barrio','Bebidas',2)
) as x(slug,nombre,orden) where e.slug=x.slug on conflict (empresa_id,nombre) do nothing;

insert into productos (empresa_id,categoria_id,nombre,descripcion,precio_mxn,orden_visual)
select e.id,c.id,x.nombre,x.descripcion,x.precio,x.orden from empresas e
join categorias c on c.empresa_id=e.id
cross join lateral (values
 ('cafe-xolo','Cafés','Latte de olla','Café con canela y piloncillo',55.00,1),
 ('cafe-xolo','Cafés','Americano','Café de especialidad',42.00,2),
 ('cafe-xolo','Pan dulce','Concha de vainilla','Horneada hoy',28.00,1),
 ('mercado-la-milpa','Frutas y verduras','Canasta de temporada','Selección de fruta local',95.00,1),
 ('mercado-la-milpa','Despensa','Miel de abeja','Frasco de 250 g',120.00,1),
 ('tacos-del-barrio','Tacos','Taco al pastor','Tortilla recién hecha',22.00,1),
 ('tacos-del-barrio','Tacos','Taco de setas','Opción vegetariana',28.00,2),
 ('tacos-del-barrio','Bebidas','Agua de jamaica','Vaso de 500 ml',25.00,1)
) as x(slug,categoria,nombre,descripcion,precio,orden)
where e.slug=x.slug and c.nombre=x.categoria on conflict (empresa_id,nombre) do nothing;

with cafe as (select id from empresas where slug='cafe-xolo'), pedido as (
 insert into pedidos (empresa_id,origen,items_json,total_mxn,estado,num_ref,codi_qr_id,transaction_id,pagado_en)
 select id,'web','[{"nombre":"Latte de olla","cantidad":1,"precioUnitario":55}]',55,'pagado','SEED-CAFE-001','seed-cafe-qr-001','seed-cafe-tx-001',now() from cafe
 on conflict (num_ref) do update set num_ref=excluded.num_ref returning id,empresa_id
)
insert into pagos_codi (pedido_id,empresa_id,codi_qr_id,transaction_id,monto_mxn,estado)
select id,empresa_id,'seed-cafe-qr-001','seed-cafe-tx-001',55,'pagado' from pedido on conflict (codi_qr_id) do nothing;

insert into resenas (empresa_id,pedido_id,nombre_cliente,calificacion,comentario,verificada_con_pago)
select p.empresa_id,p.id,'María',5,'Muy rico y el cobro fue rápido.',true from pedidos p where p.num_ref='SEED-CAFE-001'
on conflict (pedido_id) do nothing;
