# CONTRATO DE API — Cotizaciones, Almacén/Reservas y Anticipos

**Proyecto:** `backend` (Express 5 + TypeScript ESM + zod v3 + pg/Supabase)
**Prefijo global:** `/api`
**Versionado:** ninguno. Las 3 features son aditivas y compatibles con el frontend actual; no se rompe ningún contrato existente. (Ver §6, D11.)
**Alcance de este documento:** solo diseño. No contiene código de implementación.

---

## 0. Convenciones verificadas en el código actual (que este contrato respeta)

Leídas de `server.ts`, `assistant.routes.ts`, `payments.routes.ts`, `webhook.routes.ts`,
`business.routes.ts`, `catalog.routes.ts`, `lib/errors.ts`, `lib/orders.ts`, `db.ts`,
`services/pey.service.ts`, `db/schema.sql`, `package.json`:

| Aspecto | Convención existente | Cómo la respeta este contrato |
|---|---|---|
| Errores | `HttpError(status, msg)` → `{ "error": string }`; `notFound(res)` → `404 { "error": "Recurso no encontrado" }`; `ZodError` → `400 { "error": "Solicitud inválida", "details": ... }` | Todos los errores nuevos usan exactamente ese shape y esos mensajes |
| Recurso inexistente | `notFound(res)` → `404 { "error": "Recurso no encontrado" }` | 404 con ese mensaje literal |
| Regla de negocio fallida | `throw new HttpError(400\|409, '<mensaje específico en español>')` | 400 (entrada inválida / pertenencia) o 409 (estado/conflicto) con mensaje literal en §1 |
| Creación | `res.status(201).json(fila RETURNING *)` | 201 + fila en snake_case |
| PATCH sin cambios | `HttpError(400, 'No hay cambios')` (catálogo) | Mismo mensaje |
| Params | `z.string().uuid().parse(req.params.x)` | Igual |
| Body | `z.object(...).parse(req.body)` inline en la ruta | Igual (esquemas zod listados en §1) |
| Naming API | camelCase en requests y en los dos endpoints "de flujo" (`assistant`, `pagos/qr`); snake_case (filas de BD) en todo lo demás | Requests en camelCase; objetos cotización/reserva/almacén devueltos como fila snake_case (§6, D14) |
| Auth | No existe autenticación en ninguna ruta | Se mantiene: aislamiento solo por `empresaId` en la ruta (riesgo §6, R9) |
| Paginación | No existe (`finanzas` usa `LIMIT 100` a pelo) | Se define por primera vez en §1.4 (query params `limite`/`desplazamiento`, respuesta array plano) |
| NUMERIC | `pg` devuelve NUMERIC como string | Los montos nuevos (`total_mxn`, `monto_acordado_mxn`, `saldo_pendiente_mxn`) llegan como string, igual que `total_mxn` hoy |
| Migraciones | **No existe** `backend/db/migrations/`; solo `db/schema.sql` idempotente + script `db:seed` | Se creará `db/migrations/` (§2.6) y `schema.sql` se actualizará en paralelo |
| Tests | Aún no hay Vitest instalado ni archivos `*.test.ts` | Toda lógica de negocio nueva vive en `src/lib/*.ts`, separada de Express y testeable (§4, §7) |

**Contexto decidido por el usuario (inamovible):**
1. `usuario_id` es `TEXT` libre **sin foreign key** (no existe tabla `usuarios`; el frontend hoy pasa `'1'`). Aplica a cotizaciones, pedidos, pagos_codi y reservas.
2. `disponibilidad_resumen` se **deriva** consultando `almacen_items` (nunca llega como string del cliente). Sin registro de almacén → fallback `"Sujeto a preparación/stock"`.
3. Migración nueva en `backend/db/migrations/` **y** actualización de `backend/db/schema.sql` para instalaciones limpias.
4. Tests con Vitest (no escritos aquí): la lógica debe quedar separada de Express.

---

## 1. Endpoints

### 1.0 Resumen

| # | Método | Ruta | Estado | Auth / params |
|---|---|---|---|---|
| 1 | POST | `/api/empresas/:empresaId/asistente` | **Modificado** | sin auth; `:empresaId` UUID |
| 2 | POST | `/api/cotizaciones` | **Nuevo** | sin auth; `empresaId` en body |
| 3 | GET | `/api/cotizaciones/:cotizacionId` | **Nuevo** | sin auth; UUID en path |
| 4 | GET | `/api/empresas/:empresaId/cotizaciones` | **Nuevo** | sin auth; `:empresaId` UUID + query de filtros/paginación |
| 5 | PATCH | `/api/cotizaciones/:cotizacionId/estado` | **Nuevo** | sin auth; UUID en path |
| 6 | GET | `/api/empresas/:empresaId/almacen-reservas` | **Nuevo** | sin auth; `:empresaId` UUID + query |
| 7 | POST | `/api/empresas/:empresaId/reservas` | **Nuevo** | sin auth; `:empresaId` UUID |
| 8 | PATCH | `/api/empresas/:empresaId/reservas/:reservaId` | **Nuevo** | sin auth; UUIDs en path |
| 9 | POST | `/api/pagos/qr` | **Modificado** | sin auth; body |
| 10 | GET | `/api/pedidos/:pedidoId/estado` | **Modificado** | sin auth; UUID en path |
| 11 | POST | `/api/webhooks/pey` | **Modificado** | firma HMAC `webhook-signature` / `x-pey-signature` (existente) |
| — | POST | `/api/pos/cobrar` | Sin cambios | hereda `modalidadPago` con default `'total'` (§1.9) |

**Montaje:** los routers nuevos (`cotizacion.routes.ts`, `almacen.routes.ts`) se agregan a la
línea existente de `server.ts`:
`app.use('/api', catalogRoutes, assistantRoutes, paymentRoutes, businessRoutes, cotizacionRoutes, almacenRoutes)`.
**No se toca** el orden del webhook (raw body debe seguir antes de `express.json()`).

---

### 1.1 MODIFICADO — `POST /api/empresas/:empresaId/asistente`

Persiste una cotización cuando el body incluye `cotizacion`; si no, se comporta exactamente
como hoy (retrocompatible: solo se agrega el campo `cotizacion: null`).

**Params:** `:empresaId` → `z.string().uuid()`

**Request body (zod):**
```
z.object({
  mensaje: string min(1) max(1000),                 // existente
  carrito: array({ productoId: uuid, cantidad: coerce int min(1) }).default([]),  // existente
  usuarioId: string min(1) max(64).default('1'),    // nuevo
  cotizacion: z.object({                             // nuevo, OPCIONAL
    tipoEntrega: z.enum(['recoger_en_tienda','envio_local','acordar']).default('recoger_en_tienda'),
    fechaHoraEntregaSolicitada: z.string().datetime({ offset: true }).optional(),
    notasEntrega: string max(500).default(''),
    esAnticipo: boolean default(false),
    montoAcordadoMxn: coerce number positive().optional()
  }).optional()
}).parse(req.body)
```
Presencia de `cotizacion` ⇒ intención de persistir (no hay flag `persistir`).

**Reglas de negocio adicionales (cuando `cotizacion` está presente):**
- Los items persistidos son **los mismos que se devuelven en `itemsSugeridos`** (carrito ∪ coincidencias por palabra), para que `totalEstimado` == `cotizacion.total_mxn` (§6, D5).
- `itemsSugeridos` vacío → `400 { "error": "No hay artículos para cotizar" }`.
- `esAnticipo === true` y sin `montoAcordadoMxn` → `400 { "error": "Para esAnticipo se requiere montoAcordadoMxn" }`.
- `montoAcordadoMxn > total` → `400 { "error": "montoAcordadoMxn no puede superar el total" }`.
- `fechaHoraEntregaSolicitada` en el pasado → `400 { "error": "fechaHoraEntregaSolicitada debe ser una fecha futura" }`.
- Precio/validación de productos vía `pricedItems()` de `lib/orders.ts` (reutiliza mensajes existentes).

**Response 200 (campos existentes + uno nuevo):**
```json
{
  "respuesta": "¡Listo! ...",
  "itemsSugeridos": [ { "productoId": "uuid", "nombre": "...", "cantidad": 1, "precioUnitario": 55, "subtotal": 55 } ],
  "totalEstimado": 110,
  "catalogo": [ ... ],
  "cotizacion": null
}
```
Cuando se persiste, `cotizacion` es la **fila completa snake_case** (forma exacta en §1.2).

**Errores:**

| Status | Body | Cuándo |
|---|---|---|
| 400 | `{ "error": "Solicitud inválida", "details": ... }` | falla zod |
| 400 | `{ "error": "No hay artículos para cotizar" }` | `cotizacion` presente y 0 items computados |
| 400 | `{ "error": "Para esAnticipo se requiere montoAcordadoMxn" }` | regla de negocio |
| 400 | `{ "error": "montoAcordadoMxn no puede superar el total" }` | regla de negocio |
| 400 | `{ "error": "fechaHoraEntregaSolicitada debe ser una fecha futura" }` | regla de negocio |
| 400 | `{ "error": "Hay un producto inexistente o no disponible" }` | desde `pricedItems` |
| 404 | `{ "error": "Recurso no encontrado" }` | empresa no existe |
| 500 | `{ "error": "Error interno del servidor" }` | excepción no manejada |

---

### 1.2 NUEVO — `POST /api/cotizaciones`

Creación directa de cotización sin pasar por el bot (botón "cotizar" del frontend).
`empresaId` va en el body (ruta global, estilo `POST /api/pagos/qr`; ver §6, D13).

**Request body (zod):**
```
z.object({
  empresaId: uuid,
  usuarioId: string min(1) max(64).default('1'),
  items: array({ productoId: uuid, cantidad: coerce int min(1).max(9999) }).min(1).max(100),
  tipoEntrega: z.enum(['recoger_en_tienda','envio_local','acordar']).default('recoger_en_tienda'),
  fechaHoraEntregaSolicitada: z.string().datetime({ offset: true }).optional(),
  notasEntrega: string max(500).default(''),
  esAnticipo: boolean default(false),
  montoAcordadoMxn: coerce number positive().optional()
}).parse(req.body)
```

**Reglas de negocio:** mismas 4 reglas del §1.1 (sin `itemsSugeridos`: aquí `items` es explícito,
`min(1)` ya cubre "No hay artículos para cotizar"). La disponibilidad **no bloquea** la creación:
se calcula y se guarda en `disponibilidad_resumen` (§1.8).

**Response 201 — fila de `cotizaciones` (snake_case):**
```json
{
  "id": "uuid",
  "folio": "COT-000123",
  "empresa_id": "uuid",
  "usuario_id": "1",
  "items_json": [
    { "productoId": "uuid", "nombre": "Latte de olla", "cantidad": 2, "precioUnitario": 55, "subtotal": 110 }
  ],
  "total_mxn": "110.00",
  "disponibilidad_resumen": "Latte de olla: Disponible; Concha de vainilla: Sujeto a preparación/stock",
  "tipo_entrega": "recoger_en_tienda",
  "fecha_hora_entrega_solicitada": "2026-12-11T15:00:00.000Z",
  "notas_entrega": "Portón negro",
  "es_anticipo": false,
  "monto_acordado_mxn": null,
  "saldo_pendiente_mxn": "0.00",
  "estado": "cotizada",
  "pedido_id": null,
  "creada_en": "2026-12-10T18:00:00.000Z",
  "actualizada_en": null
}
```
Notas: `items_json` usa claves camelCase internas (mismo shape que `pedidos.items_json`, §6 D14b).
`total_mxn` / `monto_acordado_mxn` / `saldo_pendiente_mxn` llegan como **string** (NUMERIC de pg).
La data anterior es suficiente para armar el mensaje de WhatsApp en el frontend (folio, items,
totales, disponibilidad y entrega) — el backend **no** genera el texto (§6, D6).

**Errores:**

| Status | Body | Cuándo |
|---|---|---|
| 400 | `{ "error": "Solicitud inválida", "details": ... }` | falla zod |
| 400 | `{ "error": "Para esAnticipo se requiere montoAcordadoMxn" }` | `esAnticipo=true` sin monto |
| 400 | `{ "error": "montoAcordadoMxn no puede superar el total" }` | monto > total |
| 400 | `{ "error": "fechaHoraEntregaSolicitada debe ser una fecha futura" }` | fecha pasada |
| 400 | `{ "error": "Hay un producto inexistente o no disponible" }` | desde `pricedItems` |
| 404 | `{ "error": "Recurso no encontrado" }` | empresa no existe |
| 500 | `{ "error": "Error interno del servidor" }` | excepción |

---

### 1.3 NUEVO — `GET /api/cotizaciones/:cotizacionId`

Lectura puntual (por id; mismo patrón que `GET /api/pedidos/:pedidoId/estado`).

**Params:** `z.string().uuid()`.
**Response 200:** la fila de cotización con la forma exacta del §1.2.
**Errores:** `404 { "error": "Recurso no encontrado" }` · `400 { "error": "Solicitud inválida", ... }` (UUID inválido).

---

### 1.4 NUEVO — `GET /api/empresas/:empresaId/cotizaciones`

Lista paginada/filtrada de cotizaciones de una empresa.

**Params:** `:empresaId` → uuid.

**Query (zod):**
```
estado:       z.enum(['cotizada','enviada_whatsapp','anticipo_pagado','pagada','convertida_pedido']).optional()
usuarioId:    string min(1).max(64).optional()
limite:       coerce int min(1) max(500).default(100)
desplazamiento: coerce int min(0).default(0)
```

**Response 200:** **array plano** de filas de cotización (shape §1.2), `ORDER BY creada_en DESC, folio DESC`, `LIMIT limite OFFSET desplazamiento`.
Sin envoltorio `{items,total}` — se mantiene el estilo de `GET /api/empresas` (§6, D12).

**Errores:** `404 { "error": "Recurso no encontrado" }` (empresa) · `400 { "error": "Solicitud inválida", ... }` (query inválida).

---

### 1.5 NUEVO — `PATCH /api/cotizaciones/:cotizacionId/estado`

Actualización de estado. **Un solo endpoint** con máquina de estados (§3.1); no hay
sub-recursos `/enviar-whatsapp` ni `/convertir`.

**Request body (zod):**
```
z.object({
  estado: z.enum(['cotizada','enviada_whatsapp','anticipo_pagado','pagada','convertida_pedido']),
  pedidoId: uuid.optional()
}).parse(req.body)
```

**Transiciones que acepta este endpoint (solo manuales):**

| Desde | Hacia | Condición |
|---|---|---|
| `cotizada` | `enviada_whatsapp` | ninguna |
| `enviada_whatsapp` | `convertida_pedido` | requiere `pedidoId` |
| `cotizada` | `convertida_pedido` | requiere `pedidoId` |
| (cualquiera de las 3 anteriores) | mismo estado ya alcanzado | idempotente → 200 sin cambios |

**Transiciones que RECHAZA (409):** hacia `anticipo_pagado` o `pagada` (las escribe exclusivamente
el flujo de pago/webhook), retrocesos (`enviada_whatsapp → cotizada`), y `pagada` hacia cualquier lado.

**Validaciones con `pedidoId`:**
- Sin `pedidoId` en `convertida_pedido` → `400 { "error": "Se requiere pedidoId para estado convertida_pedido" }`.
- Pedido inexistente o de otra empresa → `400 { "error": "El pedido no existe o no pertenece a la empresa" }`.
- Cotización ya convertida con **otro** `pedidoId` → `409 { "error": "La cotización ya está convertida en pedido" }` (mismo `pedidoId` → idempotente 200).

**Response 200:** fila de cotización actualizada (§1.2), con `actualizada_en` refrescado.

**Errores:**

| Status | Body | Cuándo |
|---|---|---|
| 400 | `{ "error": "Solicitud inválida", "details": ... }` | falla zod |
| 400 | `{ "error": "Se requiere pedidoId para estado convertida_pedido" }` | falta pedidoId |
| 400 | `{ "error": "El pedido no existe o no pertenece a la empresa" }` | pedidoId inválido |
| 404 | `{ "error": "Recurso no encontrado" }` | cotización no existe |
| 409 | `{ "error": "Transición de estado no permitida" }` | hacia pago o retroceso |
| 409 | `{ "error": "La cotización ya está convertida en pedido" }` | pedidoId distinto al vinculado |
| 500 | `{ "error": "Error interno del servidor" }` | excepción |

---

### 1.6 NUEVO — `GET /api/empresas/:empresaId/almacen-reservas`

Vista única de stock y reservas de la empresa.

**Params:** `:empresaId` → uuid.

**Query (zod):**
```
fecha:         z.string().date().optional()          // filtra reservas (YYYY-MM-DD)
estado:        z.enum(['reservada','confirmada','entregada','cancelada']).optional()
usuarioId:     string min(1).max(64).optional()
productoId:    uuid.optional()
limite:        coerce int min(1) max(500).default(100)
desplazamiento: coerce int min(0).default(0)
```
`limite`/`desplazamiento` aplican solo a `reservas` (orden `creado_en DESC`).
Los filtros sin `fecha` aplican sobre todas las reservas de la empresa.

**Response 200:**
```json
{
  "almacen": [
    {
      "id": "uuid", "empresa_id": "uuid", "producto_id": "uuid",
      "stock_actual": 10, "stock_reservado": 3, "stock_disponible": 7,
      "requiere_entrega_o_reserva": true,
      "capacidad_por_franja": null,
      "actualizado_en": "..."
    }
  ],
  "reservas": [
    { "id": "uuid", "empresa_id": "uuid", "producto_id": "uuid", "usuario_id": "1",
      "cotizacion_id": null, "fecha_reserva": "2026-12-11", "franja_horaria": "14:00-16:00",
      "cantidad": 2, "estado": "reservada", "creado_en": "..." }
  ]
}
```
`stock_disponible` es **derivado** (`stock_actual - stock_reservado`), no una columna.
Solo se listan productos **con** registro en `almacen_items`; los que no tienen registro se ven en
las cotizaciones con el fallback `Sujeto a preparación/stock` (§1.8).

**Errores:** `404 { "error": "Recurso no encontrado" }` (empresa) · `400 { "error": "Solicitud inválida", ... }` (query).

---

### 1.7 NUEVO — `POST /api/empresas/:empresaId/reservas`

Reserva por franja con validación de stock + capacidad.

**Request body (zod):**
```
z.object({
  productoId: uuid,
  usuarioId: string min(1) max(64).default('1'),
  cotizacionId: uuid.optional(),
  fechaReserva: z.string().date(),                     // YYYY-MM-DD
  franjaHoraria: z.enum(['08:00-10:00','10:00-12:00','12:00-14:00',
                         '14:00-16:00','16:00-18:00','18:00-20:00','20:00-22:00']),
  cantidad: coerce int min(1).max(9999)
}).parse(req.body)
```

**Secuencia de validación (dentro de una transacción SQL; orden relevante para concurrencia):**
1. Empresa existe → si no, `404`.
2. Producto existe y pertenece a la empresa → si no, `404 { "error": "Recurso no encontrado" }`.
   Existe pero `disponible = false` → `400 { "error": "El producto no está disponible" }`.
3. Si viene `cotizacionId`: cotización existe (404) y pertenece a la empresa (400, §1.5);
   si `usuarioId` del body difiere del `usuario_id` de la cotización → `409 { "error": "El usuarioId no coincide con la cotización" }`.
4. `fechaReserva >= CURRENT_DATE` (UTC) → si no, `400 { "error": "fechaReserva no puede ser anterior a hoy" }`.
5. `SELECT ... FROM almacen_items WHERE empresa_id=$1 AND producto_id=$2 FOR UPDATE`:
   - sin fila → `409 { "error": "El producto no tiene registro de almacén" }`.
6. **Stock:** `stock_actual - stock_reservado >= cantidad` → si no,
   `409 { "error": "Stock insuficiente para la fecha y franja solicitadas" }`.
7. **Capacidad por franja** (solo si `capacidad_por_franja IS NOT NULL`): suma de `cantidad` de
   reservas con `estado IN ('reservada','confirmada')` para el mismo
   `(empresa_id, producto_id, fecha_reserva, franja_horaria)` + cantidad pedida ≤ capacidad → si no,
   `409 { "error": "Capacidad de la franja excedida" }`.
   (El paso 5 ya bloqueó la fila, así que concurrentes del mismo producto se serializan aquí.)
8. `UPDATE almacen_items SET stock_reservado = stock_reservado + $cantidad` (condicional, re-verificando
   el stock) + `INSERT` de la reserva → **201** con la fila de reserva (shape del §1.6).

**Response 201:** fila de `reservas_franjas` (§1.6).

**Errores:**

| Status | Body | Cuándo |
|---|---|---|
| 400 | `{ "error": "Solicitud inválida", "details": ... }` | falla zod (franja fuera de enum, fecha mal formada, etc.) |
| 400 | `{ "error": "La cotización no pertenece a la empresa" }` | cotización de otra empresa |
| 400 | `{ "error": "El producto no está disponible" }` | `disponible=false` |
| 400 | `{ "error": "fechaReserva no puede ser anterior a hoy" }` | fecha pasada |
| 404 | `{ "error": "Recurso no encontrado" }` | empresa / producto / cotización no existen |
| 409 | `{ "error": "El usuarioId no coincide con la cotización" }` | usuario distinto |
| 409 | `{ "error": "El producto no tiene registro de almacén" }` | sin fila en `almacen_items` |
| 409 | `{ "error": "Stock insuficiente para la fecha y franja solicitadas" }` | `disponible < cantidad` |
| 409 | `{ "error": "Capacidad de la franja excedida" }` | cupo por franja superado |
| 500 | `{ "error": "Error interno del servidor" }` | excepción |

---

### 1.8 NUEVO — `PATCH /api/empresas/:empresaId/reservas/:reservaId`

Cambia estado y/o franja/fecha de una reserva, con efectos de stock.

**Request body (zod):** `bodyParcial = z.object({ estado: enum, franjaHoraria: enum, fechaReserva: z.string().date() }).partial()` y validación en runtime:
sin ningún campo → `400 { "error": "No hay cambios" }`.

**Efectos de stock por transición de estado:**

| Transición | Efecto en `almacen_items` |
|---|---|
| `reservada → confirmada` | ninguno (sigue reservado) |
| `reservada → cancelada` | `stock_reservado -= cantidad` (libera) |
| `confirmada → cancelada` | `stock_reservado -= cantidad` (libera) |
| `reservada → entregada` | `stock_actual -= cantidad` y `stock_reservado -= cantidad` |
| `confirmada → entregada` | `stock_actual -= cantidad` y `stock_reservado -= cantidad` |

Con `UPDATE` condicional (`WHERE stock_reservado >= $cantidad`); si `rowCount = 0` (invariante
rota) → rollback + `409 { "error": "No se pudo actualizar el stock de la reserva" }` (nunca en silencio).

**Validación de `franjaHoraria` / `fechaReserva` nuevos:** solo si la reserva está en
`reservada` o `confirmada`; en `entregada`/`cancelada` → `409 { "error": "La reserva ya no puede modificarse" }`.
Cambiar franja/fecha **no** altera el stock (misma cantidad y producto).

**Transiciones de estado permitidas (detalladas en §3.2):**
- `reservada → confirmada | entregada | cancelada`
- `confirmada → entregada | cancelada`
- `entregada →` ninguna · `cancelada →` ninguna
- cualquier otra → `409 { "error": "Transición de reserva no permitida" }`
- mismo estado (solo si además no cambió franja/fecha) → 200 idempotente

**Response 200:** fila de reserva actualizada.

**Errores:** `400 Solicitud inválida` · `400 "No hay cambios"` · `404 "Recurso no encontrado"` ·
`409 "Transición de reserva no permitida"` · `409 "La reserva ya no puede modificarse"` ·
`409 "No se pudo actualizar el stock de la reserva"` · `500 "Error interno del servidor"`.

---

### 1.9 MODIFICADO — `POST /api/pagos/qr`

Agrega anticipos y `usuario_id`; el flujo normal queda idéntico.

**Request body (zod) — `paymentInput` actual + extensiones:**
```
paymentInput.extend({
  usuarioId: string min(1).max(64).optional(),
  cotizacionId: uuid.optional(),
  modalidadPago: z.enum(['total','anticipo']).default('total'),
  montoAcordadoMxn: coerce number positive().optional()
})
```
Conservar el `superRefine` existente (`pedidoId` **o** `empresaId`+`items`) y agregar:
`modalidadPago === 'anticipo' && !cotizacionId && !montoAcordadoMxn` → issue
`'Envía montoAcordadoMxn o cotizacionId para modalidadPago anticipo'`.

**Reglas:**
1. **Resolución del pedido:**
   - `pedidoId` → pedido existente.
   - `cotizacionId` → cotización existe (404); si además viene `empresaId` distinto del de la
     cotización → `400 { "error": "La cotización no pertenece a la empresa" }`; estado de la cotización
     ∈ {`cotizada`,`enviada_whatsapp`,`convertida_pedido`,`anticipo_pagado`} (si es `pagada` →
     `409 { "error": "La cotización ya está pagada" }`); si ya tiene `pedido_id` y llega un `pedidoId`
     distinto → `400 { "error": "El pedidoId no corresponde a la cotización" }`.
     **Si no tiene pedido, se crea** desde la cotización (items/total congelados, §6 D7):
     `origen='web'`, `usuario_id`, `es_anticipo`, `monto_acordado_mxn` copiados de la cotización,
     `estado='pendiente_pago'`, `num_ref` con el formato existente `XOL-${Date.now()}-${id.slice(0,8)}`.
     La cotización queda enlazada (`pedido_id`) y pasa a `convertida_pedido` (§6, D8).
   - `empresaId`+`items` → `createOrder` existente (sin cambios).
2. **`usuarioId` (si viene en el body):**
   - vs `cotizacion.usuario_id` → `409 { "error": "El usuarioId no coincide con la cotización" }`.
   - vs `pedido.usuario_id` → `409 { "error": "El usuarioId no coincide con el pedido" }`.
   - Si **no** viene, se usa el `usuario_id` del pedido/cotización para `pagos_codi.usuario_id`.
3. **Monto del QR (decisión §6, D3):**
   - `modalidadPago='anticipo'` → monto = `montoAcordadoMxn` (del body) o
     `cotizacion.monto_acordado_mxn` (si viene de cotización; sin ninguno → el `superRefine` ya falló).
     Si el pedido/cotización ya tiene `monto_acordado_mxn` y el body trae otro distinto →
     `400 { "error": "montoAcordadoMxn no puede superar el total" }` si excede el total; si es menor,
     se acepta el del body y se actualiza `pedidos.monto_acordado_mxn` + `es_anticipo=true`.
   - `modalidadPago='total'` → monto = `total_mxn − pagos ya confirmados` (= `total_mxn` cuando no
     hay anticipos, idéntico a hoy). Si el saldo es 0 → `409 { "error": "El pedido no tiene saldo pendiente" }`.
   - `montoAcordadoMxn > total_mxn` → `400 { "error": "montoAcordadoMxn no puede superar el total" }`.
4. Guards existentes que se conservan: `404 "Pedido no encontrado"` · `409 "Este pedido ya fue pagado"`
   (§6, R7 sugiere ampliarlo) · `502 "Pey rechazó el QR: ..."` · `502 "Pey no devolvió el identificador del QR"`.
5. Escrituras: `pedidos.num_ref/codi_qr_id` (y `usuario_id`/`monto_acordado_mxn`/`es_anticipo` si aplica);
   `INSERT`/`UPDATE` en `pagos_codi` con `modalidad_pago`, `usuario_id`, `monto_acordado_mxn`,
   `monto_mxn` = monto del QR. Si el pedido ya tiene un QR `pendiente`, se marca `'expirado'` antes
   del INSERT (índice único parcial, §6 R2).

**Response 201 (existentes + nuevos campos):**
```json
{
  "pedidoId": "uuid",
  "numRef": "XOL-1765400000000-ab12cd34",
  "codiQrId": "...",
  "qr": { },
  "expiresAt": "...",
  "montoMxn": 100,
  "totalMxn": 250,
  "concepto": "Pago Xolore XOL-...",
  "estado": "pendiente_pago",
  "modalidadPago": "anticipo",
  "montoAcordadoMxn": 100,
  "saldoPendienteMxn": 150,
  "usuarioId": "1",
  "cotizacionId": "uuid"
}
```
`montoMxn` = monto del QR (anticipo o saldo; en flujo normal = total, igual que hoy).
`estado` = estado **real** del pedido (hoy está hardcodeado a `'pendiente_pago'`; en el camino normal
no cambia, en uno con anticipo devuelve `'anticipo_pagado'` — §6 R8).
`montoAcordadoMxn`, `usuarioId` y `cotizacionId` pueden ser `null`.

**Errores (además de los zod y los existentes del §1.1):**

| Status | Body | Cuándo |
|---|---|---|
| 400 | `{ "error": "Envía pedidoId o empresaId e items" }` | existente |
| 400 | `{ "error": "Envía montoAcordadoMxn o cotizacionId para modalidadPago anticipo" }` | anticipo sin monto |
| 400 | `{ "error": "montoAcordadoMxn no puede superar el total" }` | monto > total |
| 400 | `{ "error": "La cotización no pertenece a la empresa" }` | empresaId ≠ cotización |
| 400 | `{ "error": "El pedidoId no corresponde a la cotización" }` | pedidoId ≠ pedido vinculado |
| 404 | `{ "error": "Pedido no encontrado" }` · `{ "error": "Recurso no encontrado" }` | pedido / cotización |
| 409 | `{ "error": "Este pedido ya fue pagado" }` | existente |
| 409 | `{ "error": "La cotización ya está pagada" }` | cotización en `pagada` |
| 409 | `{ "error": "El pedido no tiene saldo pendiente" }` | modalidad `total` con saldo 0 |
| 409 | `{ "error": "El usuarioId no coincide con el pedido" }` | usuario ≠ pedido |
| 409 | `{ "error": "El usuarioId no coincide con la cotización" }` | usuario ≠ cotización |
| 502 | `{ "error": "Pey rechazó el QR: ..." }` | existente |

---

### 1.10 MODIFICADO — `GET /api/pedidos/:pedidoId/estado`

Verificación/polling del frontend (incluye la verificación del anticipo).

**Response 200 — campos existentes + nuevos:**
```json
{
  "id": "uuid",
  "estado": "anticipo_pagado",
  "total_mxn": "250.00",
  "num_ref": "XOL-...",
  "codi_qr_id": "...",
  "transaction_id": "TX1",
  "pagado_en": null,
  "usuario_id": "1",
  "monto_acordado_mxn": "100.00",
  "saldo_pendiente_mxn": "150.00",
  "pagos": [
    { "id": "uuid", "modalidad_pago": "anticipo", "monto_mxn": "100.00",
      "monto_pagado_mxn": "100.00", "estado": "pagado",
      "transaction_id": "TX1", "creado_en": "...", "pagado_en": "..." }
  ]
}
```
`saldo_pendiente_mxn` se **calcula en lectura** (`monto_comprometido − pagos confirmados`, §3.3);
`pagos` permite al frontend ver "adelanto verificado" o "discrepancia en revisión".

**Errores:** `404 { "error": "Recurso no encontrado" }` · `400 { "error": "Solicitud inválida", ... }` · `500`.

---

### 1.11 MODIFICADO — `POST /api/webhooks/pey`

Misma autenticación (HMAC) y parsing existentes. Cambia **solo** la rama de decisión de montos,
que pasa a delegar en la función pura §4.

**Mantenido idéntico:**
- `401 { "error": "Firma de webhook inválida" }`
- `400 { "error": "JSON de webhook inválido" }`
- `202 { "ignored": true }` (otros tipos de evento)
- `400 { "error": "El webhook no incluye codiQrId o transactionId" }`
- `404 { "error": "QR de CoDi no encontrado" }`
- `409 { "error": "El QR ya está asociado a otra transacción" }`
- `400 { "error": "El monto del webhook no coincide con el pedido" }` — **solo flujo normal** (sin
  `monto_acordado_mxn` en el pedido); se conserva exactamente igual (§5, caso 5).

**Nueva secuencia (transacción existente `BEGIN/COMMIT/ROLLBACK`):**
1. `SELECT * FROM pagos_codi WHERE codi_qr_id=$1 FOR UPDATE` (existente).
2. `SELECT ... FROM pedidos WHERE id=$2 FOR UPDATE` — **nuevo lock del pedido** antes de sumar
   pagos (evita carreras entre dos QR; orden de locks fijo §6 R5).
3. Llamar `evaluarPago(...)` (§4) con: `usuarioEsperado = pedidos.usuario_id`,
   `usuarioRegistro = pagos_codi.usuario_id`, `totalMxn`, `esAnticipo`, `montoAcordadoMxn`,
   `montoEsperadoMxn = pagos_codi.monto_mxn`, `montoPagadoMxn = data.amount ?? data.monto ?? monto_mxn`
   (fallback existente), `montoPagadoPrevioMxn = SUM(monto_pagado_mxn) WHERE pedido_id AND estado='pagado'`
   (excluyendo esta fila), `estadoPagoPrevio`, `transactionIdPrevio`, `transactionIdEntrante`.
4. Según veredicto:

| veredicto | Acción | Respuesta |
|---|---|---|
| `duplicado` | `COMMIT` sin cambios | `200 { "ok": true, "duplicate": true }` (existente) |
| `transaccion_distinta` | `ROLLBACK` + `throw` | `409 { "error": "El QR ya está asociado a otra transacción" }` |
| `discrepancia_monto` **en flujo normal** (sin `monto_acordado_mxn`) | `ROLLBACK` + `throw` | `400 { "error": "El monto del webhook no coincide con el pedido" }` (comportamiento actual) |
| `discrepancia_monto` **en flujo acordado** | `pagos_codi.estado='discrepancia'`, `monto_pagado_mxn`, `raw_webhook_payload`; **no** se toca el pedido ni la cotización; `COMMIT` | `200 { "ok": false, "revision": true, "motivo": "discrepancia_monto", "montoEsperadoMxn": 100, "montoPagadoMxn": 90, "diferenciaMxn": 10 }` |
| `usuario_no_coincide` | igual que discrepancia, `motivo: "usuario_no_coincide"`; `COMMIT` | `200 { "ok": false, "revision": true, "motivo": "usuario_no_coincide" }` |
| `anticipo_confirmado` | `pagos_codi.estado='pagado'`, `monto_pagado_mxn`, `transaction_id`, `pagado_en`, `raw_webhook_payload`; `pedidos.estado='anticipo_pagado'`; si hay cotización vinculada → `estado='anticipo_pagado'`, `saldo_pendiente_mxn`; `COMMIT` | `200 { "ok": true, "pedidoId": "...", "estado": "anticipo_pagado", "saldoPendienteMxn": 150 }` |
| `pago_total` | igual pero `estado='pagado'` en pedido y cotización, `saldo_pendiente_mxn = 0`, `pedidos.pagado_en=NOW()`; `COMMIT` | `200 { "ok": true, "pedidoId": "...", "estado": "pagado", "saldoPendienteMxn": 0 }` |

Los campos nuevos de la respuesta son aditivos (el frontend actual solo lee `ok`/`pedidoId`/`duplicate`).

---

## 2. Cambios de esquema SQL (diseño, sin DDL final)

### 2.1 Tablas nuevas

**`secuencias`** — contador de folios por empresa (§6, D1):

| Columna | Tipo | Constraints |
|---|---|---|
| `empresa_id` | UUID | NOT NULL, FK `empresas(id)` ON DELETE CASCADE |
| `ambito` | TEXT | NOT NULL, valor inicial `'cotizacion'` |
| `siguiente` | INTEGER | NOT NULL DEFAULT 1, CHECK `>= 1` |
| PK | | `(empresa_id, ambito)` |

**`cotizaciones`:**

| Columna | Tipo | Constraints / notas |
|---|---|---|
| `id` | UUID | PK DEFAULT `gen_random_uuid()` |
| `folio` | TEXT | NOT NULL — formato `COT-000123` (§6, D1) |
| `empresa_id` | UUID | NOT NULL, FK `empresas(id)` ON DELETE RESTRICT |
| `usuario_id` | TEXT | NOT NULL DEFAULT `'1'` — **sin FK** (decisión del usuario) |
| `items_json` | JSONB | NOT NULL — shape `{productoId, nombre, cantidad, precioUnitario, subtotal}` |
| `total_mxn` | NUMERIC(12,2) | NOT NULL, CHECK `> 0` |
| `disponibilidad_resumen` | TEXT | NOT NULL DEFAULT `''` — derivado en servidor (§1.8) |
| `tipo_entrega` | ENUM `tipo_entrega` | NOT NULL DEFAULT `'recoger_en_tienda'` |
| `fecha_hora_entrega_solicitada` | TIMESTAMPTZ | NULL |
| `notas_entrega` | TEXT | NOT NULL DEFAULT `''` |
| `es_anticipo` | BOOLEAN | NOT NULL DEFAULT `false` |
| `monto_acordado_mxn` | NUMERIC(12,2) | NULL, CHECK `> 0` |
| `saldo_pendiente_mxn` | NUMERIC(12,2) | NOT NULL DEFAULT `0`, CHECK `>= 0` |
| `estado` | ENUM `estado_cotizacion` | NOT NULL DEFAULT `'cotizada'` |
| `pedido_id` | UUID | NULL **UNIQUE**, FK `pedidos(id)` ON DELETE SET NULL |
| `creada_en` | TIMESTAMPTZ | NOT NULL DEFAULT `NOW()` |
| `actualizada_en` | TIMESTAMPTZ | NULL |

Constraints de tabla:
- `CHECK (es_anticipo = false OR monto_acordado_mxn IS NOT NULL)`
- `CHECK (monto_acordado_mxn IS NULL OR (monto_acordado_mxn > 0 AND monto_acordado_mxn <= total_mxn))`
- `UNIQUE (empresa_id, folio)`
- Índices: `(empresa_id, estado, creada_en DESC)`, `(empresa_id, usuario_id)`, `UNIQUE(pedido_id)` (viene del constraint)

**`almacen_items`:**

| Columna | Tipo | Constraints |
|---|---|---|
| `id` | UUID | PK DEFAULT `gen_random_uuid()` |
| `empresa_id` | UUID | NOT NULL, FK `empresas(id)` ON DELETE CASCADE |
| `producto_id` | UUID | NOT NULL, FK `productos(id)` ON DELETE CASCADE |
| `stock_actual` | INTEGER | NOT NULL DEFAULT 0, CHECK `>= 0` |
| `stock_reservado` | INTEGER | NOT NULL DEFAULT 0, CHECK `>= 0` |
| `requiere_entrega_o_reserva` | BOOLEAN | NOT NULL DEFAULT `false` |
| `capacidad_por_franja` | INTEGER | NULL, CHECK `> 0` (cupos por franja; NULL = sin límite) |
| `actualizado_en` | TIMESTAMPTZ | NOT NULL DEFAULT `NOW()` |

- `UNIQUE (empresa_id, producto_id)`
- `CHECK (stock_reservado <= stock_actual)`
- Índice: `(empresa_id)`

**`reservas_franjas`:**

| Columna | Tipo | Constraints |
|---|---|---|
| `id` | UUID | PK DEFAULT `gen_random_uuid()` |
| `empresa_id` | UUID | NOT NULL, FK `empresas(id)` ON DELETE CASCADE |
| `producto_id` | UUID | NOT NULL, FK `productos(id)` ON DELETE CASCADE |
| `usuario_id` | TEXT | NOT NULL DEFAULT `'1'` — **sin FK** |
| `cotizacion_id` | UUID | NULL, FK `cotizaciones(id)` ON DELETE SET NULL |
| `fecha_reserva` | DATE | NOT NULL |
| `franja_horaria` | TEXT | NOT NULL, CHECK `IN ('08:00-10:00','10:00-12:00','12:00-14:00','14:00-16:00','16:00-18:00','18:00-20:00','20:00-22:00')` |
| `cantidad` | INTEGER | NOT NULL, CHECK `> 0` |
| `estado` | ENUM `estado_reserva` | NOT NULL DEFAULT `'reservada'` |
| `creado_en` | TIMESTAMPTZ | NOT NULL DEFAULT `NOW()` |

Índices: `(empresa_id, fecha_reserva, franja_horaria)` (consulta de capacidad) ·
`(empresa_id, producto_id, estado)` (stock por producto) · `(empresa_id, usuario_id)` (filtro de lista).

### 2.2 ENUMs nuevos

```text
tipo_entrega       : 'recoger_en_tienda' | 'envio_local' | 'acordar'
estado_cotizacion  : 'cotizada' | 'enviada_whatsapp' | 'anticipo_pagado' | 'pagada' | 'convertida_pedido'
estado_reserva     : 'reservada' | 'confirmada' | 'entregada' | 'cancelada'
modalidad_pago     : 'total' | 'anticipo'
```
Creación con el patrón `DO $$ BEGIN CREATE TYPE ... EXCEPTION WHEN duplicate_object THEN NULL; END $$;`
ya usado en `schema.sql`.

`franja_horaria` **no** es ENUM: `TEXT` + `CHECK IN (...)` (§6, D9).

### 2.3 Cambios en `pedidos`

| Cambio | Detalle |
|---|---|
| Columna `usuario_id` | `TEXT NOT NULL DEFAULT '1'` — sin FK |
| Columna `monto_acordado_mxn` | `NUMERIC(12,2) NULL`, CHECK `> 0`, CHECK `<= total_mxn` |
| Columna `es_anticipo` | `BOOLEAN NOT NULL DEFAULT false`; CHECK `(es_anticipo = false OR monto_acordado_mxn IS NOT NULL)` |
| ENUM `estado_pedido` | `ALTER TYPE estado_pedido ADD VALUE IF NOT EXISTS 'anticipo_pagado'` — **ver R1** (orden de transacciones) |
| **Quitar UNIQUE** de `codi_qr_id` | → índice no único. Dos QRs por pedido (anticipo + saldo) lo romperían |
| **Quitar UNIQUE** de `transaction_id` | → índice no único. Dos transacciones por pedido lo romperían |

### 2.4 Cambios en `pagos_codi`

| Cambio | Detalle |
|---|---|
| **Quitar UNIQUE** de `pedido_id` | → reemplazar por índice **parcial** `UNIQUE (pedido_id) WHERE estado='pendiente'` (un solo QR activo a la vez; varios pagados) — **R2** |
| Columna `usuario_id` | `TEXT NOT NULL DEFAULT '1'` — sin FK (default basta: todo el tráfico actual usa `'1'`, sin backfill) |
| Columna `modalidad_pago` | ENUM `modalidad_pago NOT NULL DEFAULT 'total'` |
| Columna `monto_acordado_mxn` | `NUMERIC(12,2) NULL`, CHECK `> 0` (snapshot del acuerdo al crear el QR) |
| Columna `monto_pagado_mxn` | `NUMERIC(12,2) NULL`, CHECK `> 0` (se llena al confirmar; queda en `'discrepancia'` con el monto reportado) |
| Columna `pagado_en` | `TIMESTAMPTZ NULL` (trazabilidad del adelanto verificado) |
| CHECK `estado` | ampliado a `('pendiente','pagado','fallido','expirado','discrepancia')` — requiere `DROP CONSTRAINT pagos_codi_estado_check` + recrear |
| Índices | conservar `codi_qr_id` UNIQUE; **agregar** `(pedido_id)` simple (para `SUM` de anticipos, antes lo daba el UNIQUE que se elimina) |

### 2.5 Índices nuevos (resumen)

- `cotizaciones (empresa_id, estado, creada_en DESC)`
- `cotizaciones (empresa_id, usuario_id)`
- `UNIQUE cotizaciones (empresa_id, folio)` · `UNIQUE cotizaciones (pedido_id)`
- `almacen_items (empresa_id)`
- `reservas_franjas (empresa_id, fecha_reserva, franja_horaria)`
- `reservas_franjas (empresa_id, producto_id, estado)`
- `reservas_franjas (empresa_id, usuario_id)`
- `pagos_codi (pedido_id)` simple · `UNIQUE pagos_codi (pedido_id) WHERE estado='pendiente'`

### 2.6 Archivos de migración

1. **Nuevo:** `backend/db/migrations/001_cotizaciones_almacen_reservas_anticipos.sql`
   (una sola migración para las 3 features, como pidió el usuario).
2. **Modificado:** `backend/db/schema.sql` — mismo DDL, idempotente (`IF NOT EXISTS`,
   `DO $$ ... duplicate_object`), para que `db:seed` siga funcionando en instalaciones limpias.
   Los `INSERT` seed existentes no cambian.
3. Orden interno recomendado de la migración: ENUMs → `ALTER TYPE estado_pedido` (último, o como
   statement aparte sin transacción, ver R1) → tablas nuevas → columnas nuevas → quitar/restaurar
   constraints → índices.

---

## 3. Estados y transiciones

### 3.1 Cotización (`estado_cotizacion`)

```
cotizada ──PATCH──▶ enviada_whatsapp ──PATCH/QR──▶ convertida_pedido ──webhook──▶ anticipo_pagado ──webhook──▶ pagada
    │                                                                                  ▲
    └──────────────────────PATCH/QR────────────────────────────────────────────────────┘
                                                    (pago total directo: convertida → pagada)
```

| Transición | Quién la ejecuta | Regla |
|---|---|---|
| `cotizada → enviada_whatsapp` | frontend vía PATCH §1.5 | el negocio confirmó que mandó el mensaje de WhatsApp |
| `cotizada|enviada_whatsapp → convertida_pedido` | PATCH §1.5 (con `pedidoId`) o **automática** al generar el QR desde la cotización (§1.9) | exige `pedido_id` no nulo |
| `convertida_pedido → anticipo_pagado` | webhook §1.11 | `0 < pagado_acumulado < monto_comprometido` |
| `anticipo_pagado → pagada` | webhook §1.11 | `pagado_acumulado >= monto_comprometido` → `saldo_pendiente_mxn = 0` |
| `convertida_pedido → pagada` | webhook §1.11 | pago total directo (sin anticipo previo) |
| Retrocesos / hacia `anticipo_pagado`\|`pagada` desde el PATCH | — | **409** `Transición de estado no permitida` |
| `pagada` | terminal | sin salidas |

`saldo_pendiente_mxn` de la cotización se actualiza **en el mismo COMMIT** que el pago (§3.3).

### 3.2 Reserva (`estado_reserva`)

```
reservada ──▶ confirmada ──▶ entregada (terminal)
   │              │
   └────▶ cancelada (terminal) ◀────┘   (reservada → entregada también permitida)
```

| Transición | Efecto de stock | ¿Franja/fecha editables? |
|---|---|---|
| `reservada → confirmada` | ninguno | sí |
| `reservada → cancelada` | libera `stock_reservado -= cantidad` | sí (solo si aún no se canceló) |
| `confirmada → cancelada` | libera `stock_reservado -= cantidad` | sí |
| `reservada → entregada` | `stock_actual -= cantidad`, `stock_reservado -= cantidad` | — |
| `confirmada → entregada` | `stock_actual -= cantidad`, `stock_reservado -= cantidad` | — |
| cualquier otra | — | **409** `Transición de reserva no permitida` |
| `entregada` / `cancelada` | terminales | editar franja/fecha → **409** `La reserva ya no puede modificarse` |

**Liberación de stock al cancelar:** solo se descuenta si la transición previa era
`reservada`/`confirmada` (garantizado por la máquina de estados), con `UPDATE` condicional
`WHERE stock_reservado >= cantidad`; si falla → rollback + `409` explícito (nunca silencioso).

**Invariante:** `0 <= stock_reservado <= stock_actual` (CHECK en BD + re-verificación en cada UPDATE).

### 3.3 Pago / anticipo (`pagos_codi.estado`, `pedidos.estado`, `cotizaciones.estado`)

**Fórmula central (una sola fuente de verdad):**

```
monto_comprometido_mxn = es_anticipo ? total_mxn : COALESCE(monto_acordado_mxn, total_mxn)
saldo_pendiente_mxn     = max(0, monto_comprometido_mxn − monto_pagado_acumulado_confirmado)
```

| `pagos_codi.estado` | Quién lo pone | Efecto |
|---|---|---|
| `pendiente` | `POST /pagos/qr` | uno solo por pedido (índice parcial); si ya hay otro pendiente → se marca `expirado` antes |
| `pagado` | webhook, veredicto `anticipo_confirmado`/`pago_total` | llena `transaction_id`, `monto_pagado_mxn`, `pagado_en`, `raw_webhook_payload` |
| `discrepancia` | webhook, veredicto `discrepancia_monto`/`usuario_no_coincide` | llena `monto_pagado_mxn` (reportado) y `raw_webhook_payload`; **no** avanza pedido ni cotización; queda para revisión humana |
| `fallido` / `expirado` | hoy no se usan de forma automática (sin cron); `expirado` lo pone §1.9 al regenerar QR | — |

| `pedidos.estado` | Regla |
|---|---|
| `pendiente_pago` → `anticipo_pagado` | acumulado > 0 y < comprometido |
| `pendiente_pago` → `pagado` | acumulado >= comprometido (flujo normal completo) |
| `anticipo_pagado` → `pagado` | acumulado >= comprometido |
| `pagado` → `entregado` | regla existente, sin cambios |
| `cancelado` | no participa de pagos (ver R7) |

`cotizaciones.estado` se actualiza en el mismo COMMIT, siguiendo §3.1
(`convertida_pedido → anticipo_pagado → pagada` o `convertida_pedido → pagada`).

**Idempotencia del webhook:** el QR es la unidad. Misma fila + mismo `transactionId` →
`{ ok: true, duplicate: true }` (sin re-procesar, incluye reintentos de una discrepancia ya
registrada). Misma fila + `transactionId` distinto → `409` (mensaje existente).

---

## 4. Función pura de validación de anticipo/pago

**Archivo nuevo:** `src/lib/pagos.ts` (sin `pg`, sin `express` — testeable con Vitest tal cual).

```ts
export type EntradaEvaluacionPago = {
  usuarioEsperado: string;          // pedidos.usuario_id (o cotizacion.usuario_id)
  usuarioRegistro: string;          // pagos_codi.usuario_id (fijado al crear el QR)
  totalMxn: number;                 // pedidos.total_mxn
  esAnticipo: boolean;              // pedidos.es_anticipo
  montoAcordadoMxn: number | null;  // pedidos.monto_acordado_mxn
  montoEsperadoMxn: number;         // pagos_codi.monto_mxn (monto fijo del QR)
  montoPagadoMxn: number;           // amount/monto del webhook
  montoPagadoPrevioMxn: number;     // SUM(pagos_codi.monto_pagado_mxn) confirmados del pedido (excluye esta fila)
  estadoPagoPrevio: 'pendiente' | 'pagado' | 'discrepancia';  // pagos_codi.estado actual
  transactionIdPrevio: string | null;
  transactionIdEntrante: string;
  toleranciaMxn?: number;           // default 0.009 (la que ya usa el webhook)
};

export type ResultadoEvaluacionPago =
  | { veredicto: 'duplicado';             estadoPedido: null; estadoPago: null;                 saldoPendienteMxn: null }
  | { veredicto: 'transaccion_distinta';  estadoPedido: null; estadoPago: null;                 saldoPendienteMxn: null }
  | { veredicto: 'usuario_no_coincide';   estadoPedido: null; estadoPago: 'discrepancia';       saldoPendienteMxn: number }
  | { veredicto: 'discrepancia_monto';    estadoPedido: null; estadoPago: 'discrepancia';
      montoEsperadoMxn: number; montoPagadoMxn: number; diferenciaMxn: number;  saldoPendienteMxn: number }
  | { veredicto: 'anticipo_confirmado';   estadoPedido: 'anticipo_pagado'; estadoPago: 'pagado';
      montoPagadoAcumuladoMxn: number;   saldoPendienteMxn: number }
  | { veredicto: 'pago_total';            estadoPedido: 'pagado';            estadoPago: 'pagado';
      montoPagadoAcumuladoMxn: number;   saldoPendienteMxn: 0 };

export function evaluarPago(entrada: EntradaEvaluacionPago): ResultadoEvaluacionPago;
```

**Orden de preeminencia de las reglas (importa):**
1. **Idempotencia:** `estadoPagoPrevio !== 'pendiente'` → mismo `transactionId` = `duplicado`; distinto = `transaccion_distinta`.
2. **Usuario:** `usuarioEsperado !== usuarioRegistro` → `usuario_no_coincide`.
3. **Coincidencia de monto:** `|montoPagadoMxn − montoEsperadoMxn| > tolerancia` (default `0.009`) → `discrepancia_monto`. *(Si `montoPagadoMxn = 0` cae aquí automáticamente; no necesita caso especial.)*
4. **Cobertura:** `acumulado = montoPagadoPrevioMxn + montoPagadoMxn`;
   `comprometido = esAnticipo ? totalMxn : (montoAcordadoMxn ?? totalMxn)`;
   `acumulado >= comprometido` → `pago_total` (saldo 0), si no → `anticipo_confirmado`.
   `saldoPendienteMxn` siempre redondeado a 2 decimales (`toFixed(2)`).

**La ruta decide el HTTP a partir del veredicto** (la función no conoce HTTP):
- `discrepancia_monto` con `montoAcordadoMxn === null` (flujo normal) → la ruta lanza
  `HttpError(400, 'El monto del webhook no coincide con el pedido')` y hace ROLLBACK (igual que hoy).
- `discrepancia_monto` o `usuario_no_coincide` en flujo acordado → persiste `estado='discrepancia'` y responde `200 { ok:false, revision:true, ... }`.
- El chequeo de usuario en `POST /pagos/qr` (§1.9 regla 2) es un `!==` simple previo a crear el QR; esta función es la contraparte defensiva en el webhook.

### Tabla de casos (tests de Vitest)

| # | Caso | Entradas (resumen) | Veredicto | `estadoPago` | `estadoPedido` | `saldoPendienteMxn` | Respuesta HTTP |
|---|---|---|---|---|---|---|---|
| 1 | **Cubre total** (flujo normal) | usuario `'1'`='`1'`; total 250; esAnticipo `false`; acordado `null`; esperado 250; pagado 250; previo 0; previo `'pendiente'`; tx `TX1`→`TX1` | `pago_total` | `pagado` | `pagado` | `0` | `200 { ok:true, estado:"pagado", saldoPendienteMxn:0 }` |
| 2 | **Cubre adelanto parcial** | total 250; esAnticipo `true`; acordado 100; esperado 100; pagado 100; previo 0 | `anticipo_confirmado` | `pagado` | `anticipo_pagado` | `150` | `200 { ok:true, estado:"anticipo_pagado", saldoPendienteMxn:150 }` |
| 3 | **Saldo final tras anticipo** | total 250; esAnticipo `true`; acordado 100; esperado 150; pagado 150; previo 100; previo `'pendiente'`; tx `TX1`→`TX2` | `pago_total` | `pagado` | `pagado` | `0` | `200 { ok:true, estado:"pagado", saldoPendienteMxn:0 }` |
| 4 | **Discrepancia en anticipo (pagó menos)** | esperado 100; pagado 90; previo 0; total 250; esAnticipo `true` | `discrepancia_monto` (`diferenciaMxn: 10`) | `discrepancia` | `null` (queda `pendiente_pago`) | `250` | `200 { ok:false, revision:true, motivo:"discrepancia_monto", diferenciaMxn:10 }` + fila `discrepancia`, pedido intacto |
| 5 | **Discrepancia flujo normal** | esAnticipo `false`; acordado `null`; esperado 250; pagado 200 | `discrepancia_monto` | — | — | — | **`400 { error:"El monto del webhook no coincide con el pedido" }`** (la ruta lanza; ROLLBACK, como hoy) |
| 6 | **Usuario no coincide** | usuarioEsperado `'1'`; usuarioRegistro `'42'`; resto caso 1 | `usuario_no_coincide` | `discrepancia` | `null` | `250` | `200 { ok:false, revision:true, motivo:"usuario_no_coincide" }`. En `POST /pagos/qr` el mismo desajuste es **409** antes de crear el QR |
| 7 | **Repetido, mismo transactionId** | previo `'pagado'`; txPrevio `TX1`; txEntrante `TX1` | `duplicado` | `null` | `null` | `null` | `200 { ok:true, duplicate:true }` |
| 8 | **Repetido, transactionId distinto** | previo `'pagado'`; `TX1` vs `TX2` | `transaccion_distinta` | — | — | — | `409 { error:"El QR ya está asociado a otra transacción" }` |
| 9 | **Reintento de una discrepancia** | previo `'discrepancia'`; mismo `TX1` | `duplicado` | — | — | — | `200 { ok:true, duplicate:true }` (el registro de revisión ya existe; no se re-procesa) |
| 10 | **Dentro de tolerancia** | esperado 100; pagado 100.004 (dif 0.004 ≤ 0.009); esAnticipo `true`; total 250; previo 0 | `anticipo_confirmado` | `pagado` | `anticipo_pagado` | `150` (250 − 100.004 redondeado) | `200 { ok:true, estado:"anticipo_pagado", saldoPendienteMxn:150 }` |

Complementos de la suite: precedencia (idempotencia antes que usuario antes que monto),
`montoAcordadoMxn` distinto de `null` con `esAnticipo=false` (flujo con monto acordado/descuento),
y que `evaluarPago` no tiene efectos secundarios (misma entrada → misma salida, sin IO).

---

## 5. (contenido en §4 — tabla de casos)

> La tabla de casos pedida en el punto 4 del encargo vive al final de §4.

---

## 6. Decisiones no obvias y alternativas descartadas

**D1 — Folio de la cotización: secuencia por empresa con prefijo `COT-`.**
`folio = 'COT-' || LPAD(nextval, 6, '0')` usando la tabla `secuencias`
(`UPDATE ... SET siguiente = siguiente + 1 ... RETURNING`, atómico) + `UNIQUE (empresa_id, folio)`.
Números legibles por teléfono, ordenables y **reutilizables** (no dependen de filas existentes).
*Descartadas:* (a) `num_ref` estilo `XOL-${Date.now()}-${id}` — no legible, `Date.now()` puede
colisionar; (b) secuencia global — los números revelarían actividad entre empresas (gaps); (c)
`SELECT MAX(folio)+1` sin lock — carrera → requiere reintentos; (d) UUID — no es citable;
(e) `pg_advisory_xact_lock + COUNT(*)` — sin tabla extra, pero reutiliza folios si se borran filas
y es menos evidente de auditar.

**D2 — Idempotencia del webhook con anticipos.**
La unidad sigue siendo el QR (`pagos_codi.codi_qr_id`) + `transaction_id` dentro de la fila, ya
bajo `FOR UPDATE`. Se **agrega** `SELECT ... FROM pedidos FOR UPDATE` antes del `SUM` de pagos
confirmados, para serializar dos QR del mismo pedido. Mismo `transactionId` → `duplicate:true`;
distinto → 409 existente.
*Descartadas:* (a) tabla de eventos/deduplicación por `event_id` — más pesada y el QR ya cumple esa
función; (b) resolver la carrera solo con `ON CONFLICT` — no cubre la suma acumulada.

**D3 — El QR se genera por el monto del anticipo (o del saldo), NO por el total.**
CoDi tiene monto fijo y el webhook exige coincidencia exacta: si el QR llevara el total, el cliente
pagaría de más respecto al anticipo acordado; si llevara el total y esperáramos pago parcial,
romperíamos la verificación exacta y el 400 existente.
*Descartada:* QR por total con verificación por tolerancia/parcial — permite cerrar un anticipo sin
que el monto acordado cuadre.

**D4 — Fórmula de `monto_comprometido`.**
`es_anticipo ? total_mxn : COALESCE(monto_acordado_mxn, total_mxn)`.
Resuelve a la vez el **adelanto** (compromiso = total, saldo = total − pagado) y el
**descuento** (compromiso = monto acordado, pagarlo = pagado).
*Descartadas:* saldo siempre relativo a `total` (rompe descuentos: nunca llegaría a `pagado`);
saldo siempre relativo a `monto_acordado` (rompe anticipo: pagaría 100 de 250 y quedaría en `pagada`).

**D5 — El asistente persiste exactamente los items que muestra.**
`itemsSugeridos` (carrito ∪ coincidencias por palabra) = `items_json` de la cotización, para que
`totalEstimado == total_mxn`.
*Descartada:* persistir solo `carrito` — sería determinista, pero el total mostrado y el cotizado
podrían diferir (el usuario vería un número distinto en WhatsApp).

**D6 — El backend devuelve data estructurada; el frontend arma el mensaje de WhatsApp.**
Se incluyen folio, items, totales, `disponibilidad_resumen` y datos de entrega, pero no se genera
un string de mensaje en el servidor.
*Descartada:* campo `mensajeWhatsApp` prearmado — metería copy de negocio en el backend y sería
imposible de estilizar/localizar en el cliente.

**D7 — El pedido se crea desde la cotización con items y total congelados (sin repricing).**
`crearPedidoDesdeCotizacion` copia `items_json` y `total_mxn`; no se re-evalúa `pricedItems`.
*Descartada:* re-precificar al convertir — más fresco, pero rompe el acuerdo con el cliente si el
precio cambió entre cotizar y cobrar.

**D8 — `convertida_pedido` se asigna al generar el QR, no al confirmar el pago.**
`pagos_codi.pedido_id` es NOT NULL: el pedido debe existir desde la generación del QR.
*Descartadas:* (a) crear el pedido solo al confirmar el pago — imposible sin romper el constraint;
(b) endpoint explícito de conversión previo — paso extra sin beneficio (el mismo flujo lo hace);
(c) dejar el pedido creado pero el estado sin avanzar — inconsistente (`pedido_id` no nulo pero
estado diciendo que no se convirtió).

**D9 — `franja_horaria` como TEXT + CHECK con catálogo fijo de 7 franjas de 2 h (08:00–22:00).**
Validación en BD sin migración de ENUM (que arrastra los problemas de `ALTER TYPE`, R1) y deja
puerta a flexibilizar por empresa después.
*Descartadas:* ENUM de PostgreSQL (más rígido para horarios distintos por empresa);
texto libre con regex (no permite el CHECK de capacidad ni una lista estable que zod y BD compartan).

**D10 — Capacidad por franja como columna opcional `capacidad_por_franja` en `almacen_items`.**
`NULL` = sin límite (solo manda el stock). Aplica por producto+franja.
*Descartadas:* (a) tabla `capacidades_franja(empresa_id, franja, capacidad)` — más flexible (cupo
de la tienda por slot, independiente del producto) pero añade tabla y join para un requisito que
hoy está expresado "si aplica"; (b) no soportar capacidad — dejaría el "si aplica" sin respuesta.

**D11 — Sin versionado de URL.**
Todo es aditivo; seguir `api/...` como hoy.
*Descartada:* introducir `/api/v1` — rompe todas las rutas actuales sin necesidad. Se documenta
que, si en el futuro aparece un breaking change, será el momento de versionar.

**D12 — Paginación por query params con respuesta array plano.**
`limite` (default 100, máx 500) + `desplazamiento` (default 0), filtros en query, respuesta = array.
*Descartadas:* (a) envoltorio `{ items, total, limite, desplazamiento }` — inconsistente con
`GET /api/empresas` y `GET /pedidos/:id/estado`, que devuelven filas directas; (b) cursor
(`?despues=`) — más robusto con escrituras concurrentes, pero no hay infraestructura ni necesidad
con el volumen por empresa actual.

**D13 — `POST /api/cotizaciones` con `empresaId` en el body (no `/empresas/:id/cotizaciones`).**
Es la ruta pedida y repite el estilo de `POST /api/pagos/qr`.
*Descartada:* `POST /empresas/:empresaId/cotizaciones` — más consistente con `business.routes.ts`;
se anota la asimetría (POST body vs GET path) a propósito para no contradecir el encargo.

**D14 — Objetos nuevos en snake_case (filas de BD) dentro de respuestas.**
Igual que `GET /empresas`, `GET /pedidos/:id/estado`, `POST /categorias`, etc.
*Descartadas:* (a) camelCase uniforme — rompería el frontend que ya consume filas snake_case;
(b) transformar a camelCase solo en los endpoints nuevos — crearía dos dialectos para el mismo objeto.
**(D14b)** `items_json` usa claves camelCase **dentro** del JSONB, idéntico a `pedidos.items_json`
(que ya es así hoy en `orders.ts`), para que el frontend lea un solo shape de items.

**D15 — Discrepancia responde `200 { ok:false, revision:true }`, no 4xx.**
Evita reintentos infinitos de Pey sobre un problema de negocio que un humano debe revisar, sin
cerrarlo en silencio (queda en `pagos_codi.estado='discrepancia'` + payload crudo).
*Descartadas:* (a) 400/409 — Pey reintentaría en bucle sin que cambie nada; (b) avanzar el pedido
igual — exactamente el cierre silencioso que el encargo prohíbe.

**D16 — `PATCH /api/cotizaciones/:id/estado` único con máquina de estados.**
Un endpoint, validación centralizada de transiciones.
*Descartada:* sub-recursos (`/enviar-whatsapp`, `/convertir`) — más verbosos; `business.routes.ts`
usa un endpoint de acción puntual (`PATCH /categorias/reordenar`), pero ahí no hay máquina de
estates que proteger.

**D17 — `usuarioId` con default `'1'` en requests.**
Mantiene el frontend actual funcionando sin cambios y hace que los checks de coincidencia sean
triviales hoy.
*Riesgo asumido:* cuando el frontend mande usuarios reales los checks empezarán a importar;
mientras tanto dan una falsa sensación de validación (§6 R9).

---

## 7. Riesgos y conflictos con el código actual

**R1 — `ALTER TYPE estado_pedido ADD VALUE 'anticipo_pagado'` y el orden de transacciones.**
En PostgreSQL, un valor agregado con `ALTER TYPE ... ADD VALUE` **no puede usarse en la misma
transacción** que lo crea. Un runner que envuelva la migración en `BEGIN` fallará al hacer el
`UPDATE`/`INSERT` posterior que use `'anticipo_pagado'`.
*Mitigación:* que las sentencias `ALTER TYPE` de la migración corran fuera de transacción (psql
autocommit lo hace por defecto; **no** envolver el archivo completo en BEGIN), o ejecutarlas como
últimas sentencias del archivo. `schema.sql` para instalaciones limpias no afecta: ahí el tipo se
**crea** con el valor incluido. *Supabase SQL editor* ejecuta todo en una transacción → usar
migración por psql/CLI, no el editor.

**R2 — Constraints UNIQUE que rompen el flujo de anticipos (crítico).**
1. `pagos_codi.pedido_id UNIQUE` → impediría el segundo pago (adelanto + saldo).
   Reemplazar por índice **parcial** `UNIQUE (pedido_id) WHERE estado='pendiente'`.
   ⚠ El `INSERT ... ON CONFLICT (codi_qr_id) DO UPDATE` actual de `generateQr` **no** cubre este
   nuevo conflicto: generar otro QR mientras hay uno pendiente lanzaría `23505` → 500. Hay que
   marcar el pendiente anterior como `'expirado'` antes del INSERT (§1.9 regla 5).
2. `pedidos.codi_qr_id UNIQUE` y `pedidos.transaction_id UNIQUE` → un solo QR y una transacción por
   pedido; con anticipo + saldo habría dos. Quitarles la unicidad (mantener columnas; la historia
   completa vive en `pagos_codi`). Ningún `ON CONFLICT` los usa hoy (solo `UPDATE` planos), así que
   quitarlos es seguro.
3. `pagos_codi.estado` es un CHECK inline → hay que `DROP CONSTRAINT pagos_codi_estado_check` y
   recrearlo con `'discrepancia'`.

**R3 — El webhook hoy hace `UPDATE pedidos SET estado='pagado' ... WHERE estado <> 'pagado'`.**
Esa sentencia única debe ramificarse (§1.11) y agregarse la actualización de la cotización en el
mismo COMMIT. Si queda solo el `SET 'pagado'`, un anticipo marcaría el pedido como pagado completo.

**R4 — `generateQr` está exportado desde `payments.routes.ts`.**
Su firma y su return se amplían (§1.9). Mantener los campos actuales **idénticos** en nombre y
significado en el camino normal (`montoMxn` = total cuando no hay anticipos) para no romper a
`/api/pos/cobrar` ni al frontend. Los campos nuevos son aditivos.

**R5 — Concurrencia.**
- Reservas: `SELECT ... FOR UPDATE` de `almacen_items` **antes** del `SUM` de capacidad; todos los
  caminos del mismo producto pasan por esa fila → serializa stock y capacidad. Orden fijo:
  lock de `almacen_items` → capacity query → `UPDATE` → `INSERT`.
- Webhook: orden de locks fijo `pagos_codi` → `pedidos` (la ruta siempre en ese orden; invertirlo
  en algún sitio provocaría deadlock entre dos webhooks de pagos cruzados del mismo pedido).

**R6 — Zona horaria en `fecha_reserva`.**
`fechaReserva >= CURRENT_DATE` se evalúa en UTC; un cliente en CDMX que reserve "hoy" después de
las 18:00 recibiría rechazo (la fecha local ya cambió, la UTC aún no, o viceversa). Se decide
validar contra `CURRENT_DATE` (UTC) por simplicidad; queda documentado. *Alternativa:* validar en
el frontend o comparar con una zona horaria configurada (`config`), que hoy no existe.

**R7 — Guard de `generateQr` solo bloquea `estado = 'pagado'`.**
Un pedido `cancelado` o `entregado` hoy puede generar un QR nuevo (comportamiento preexistente).
*Recomendación:* ampliar el guard a `['pagado', 'cancelado', 'entregado']`; `anticipo_pagado`
debe **seguir permitido** (es el camino para cobrar el saldo). Confirmar antes de cambiarlo, afecta
al flujo POS actual.

**R8 — `POST /pagos/qr` devuelve `estado` hardcodeado `'pendiente_pago'`.**
Con anticipos el frontend necesita el estado real (`anticipo_pagado` en el saldo). Se cambia a
devolver el estado real; en el camino normal sigue siendo `'pendiente_pago'` (sin cambio visible).

**R9 — No hay autenticación en ninguna ruta.**
Cualquiera con un UUID puede leer/escribir cotizaciones, reservas y stock de cualquier empresa, y
crear cotizaciones a nombre de cualquier `usuario_id`. Es la convención actual del proyecto; este
contrato **no** lo arregla. Los checks de coincidencia de `usuario_id` protegen contra
inconsistencias de datos, **no** contra un atacante que mande el `usuario_id` correcto.
Fuera de alcance; conviene trazarlo como deuda.

**R10 — `disponibilidad_resumen` es un snapshot.**
Se calcula al crear la cotización y no se refresca: si el stock cambia después, el mensaje de
WhatsApp histórico dirá lo de entonces. Es intencional (D6/§1.8); el frontend no debe tratarlo
como estado vivo — para eso está `GET /almacen-reservas`.

**R11 — Carpetas y convenciones nuevas.**
No existe `backend/db/migrations/`: hay que crearla y definir el nombre
(`001_cotizaciones_almacen_reservas_anticipos.sql`). `schema.sql` debe seguir siendo ejecutable
completo e idempotente (`db:seed`). Ojo: `ADD COLUMN usuario_id ... NOT NULL DEFAULT '1'` es seguro
para las filas existentes (todo el tráfico actual usa `'1'`, no hace falta backfill).

**R12 — Vitest aún no está instalado.**
`package.json` no lo tiene. Es una dev-dependencia del stack acordado; al implementar, añadirla y
dejar toda la lógica de §3/§4 en `src/lib/*.ts` (`evaluarPago` pura; `crearCotizacion`,
`crearReserva`, `crearPedidoDesdeCotizacion` con la capa de datos inyectable/mockeable), de modo
que los tests no toquen Express ni la red.

**R13 — Finanzas y reseñas no cambian, y eso es correcto.**
`GET /finanzas` filtra `estado='pagado'` → los anticipos **no** cuentan como venta hasta cubrir el
total (decisión de negocio: la venta se reconoce al cobro completo). `POST /resenas` exige
`estado='pagado'` → sigue válido. Si más adelante se quiere "ingresos parciales" en finanzas, será
un cambio aparte de este contrato.

**R14 — Duplicación a vigilar en la revisión.**
La fórmula `monto_comprometido`/`saldo_pendiente` debe existir **una sola vez** (§4) y ser usada
por webhook, `GET /pedidos/:id/estado` y la respuesta de `POST /pagos/qr`. Si `code-reviewer` ve
la fórmula reimplementada en más de un archivo, es un hallazgo, no una mejora.

---

## 7bis. Archivos previstos al implementar (referencia, no se tocan ahora)

| Archivo | Acción |
|---|---|
| `db/migrations/001_cotizaciones_almacen_reservas_anticipos.sql` | **nuevo** |
| `db/schema.sql` | modificado (mismo DDL idempotente) |
| `src/server.ts` | modificado (montar `cotizacionRoutes`, `almacenRoutes`) |
| `src/routes/assistant.routes.ts` | modificado (body + persistencia) |
| `src/routes/payments.routes.ts` | modificado (§1.9) |
| `src/routes/webhook.routes.ts` | modificado (§1.11) |
| `src/routes/cotizacion.routes.ts` | **nuevo** (§1.2–1.5) |
| `src/routes/almacen.routes.ts` | **nuevo** (§1.6–1.8) |
| `src/lib/cotizaciones.ts` | **nuevo** (folio, `disponibilidad_resumen`, transiciones) |
| `src/lib/reservas.ts` | **nuevo** (stock/capacidad) |
| `src/lib/pagos.ts` | **nuevo** (`evaluarPago`, §4 — pura) |
