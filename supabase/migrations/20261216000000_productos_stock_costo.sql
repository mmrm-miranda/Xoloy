-- Agrega stock y costo a productos: el Almacén de Modo Tienda mostraba
-- estos datos como ejemplo fijo (no existían en el esquema real). Son
-- columnas nuevas, opcionales/con default, no tocan datos existentes.
alter table productos
  add column if not exists stock integer not null default 0 check (stock >= 0),
  add column if not exists costo_mxn numeric(12,2);
