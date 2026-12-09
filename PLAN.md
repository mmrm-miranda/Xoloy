# XOLORE — Plan Maestro
> Plataforma de comercio local con CoDi + API Pey. Hackatón México 2026.
> Este documento es la fuente de verdad. Se actualiza conforme avanzamos.

---

## ⚠️ FECHAS CRÍTICAS

| Fecha | Acción | Estado |
|---|---|---|
| **10 dic 2026 23:59 CDMX** | Postular en `pey.build` (nombre, descripción, integrantes) | ⏰ **MAÑANA** |
| **12 dic 2026** | Tener demo pública lista (margen de seguridad) | ⬜ |
| **15 dic 2026** | Cierre oficial entrega en `pey.build` | ⬜ |

---

## 1. Visión del producto

**Xolore** (Xolo + Store) une tres cosas en una sola app web:

- **Cobro instantáneo sin comisión** vía CoDi (Pey) — el diferenciador principal
- **Punto de Venta (POS)** rápido para negocios pequeños
- **Plataforma de descubrimiento** de comercio local con mapa y bot asistente

**Diferenciadores clave:**
- 0% de comisión, liquidación inmediata
- Sin trámites fiscales complejos ni APIs de pago caras
- Accesible para jóvenes y adultos mayores (Vista Clara / Letra Grande)
- Demo pública con negocios precargados — nunca aparece vacío

---

## 2. Identidad visual — Mascota Xolo

| Modo | Mascota | Personalidad |
|---|---|---|
| **Comprador** | Xolo sencillo con florecitas | Calma, confianza, sencillez. Explorar mapa, pedir con bot, pagar QR. |
| **Vendedor / POS** | Xolo alebrije con alas | Energía artesanal. Cobrar sin comisiones, finanzas ordenadas. |
| **Pago confirmado** | Xolo alebrije (ambos modos) | Celebración cuando entra el dinero. |

**Accesibilidad:** Interruptor visible **Vista Clara / Letra Grande** — textos grandes, contraste alto, botones con etiquetas claras.

**Paleta base actual:** `#B84A1A` terracota · `#4A7C6F` verde jade · `#F5F0EB` arena
**Pendiente:** Paleta oficial con colores del alebrije.

---

## 3. Funcionalidades

### Modo Comprador (sin registro obligatorio)
1. Mapa con `flutter_map` + OpenStreetMap (compatible web), filtros por categoría
2. Catálogo por negocio + bot asistente con contexto del negocio (Gemini)
3. Cobro con QR CoDi — genera cobro real vía `POST https://api.pey.mx/codi/qr`
4. Confirmación en vivo via webhook → Xolo alebrije celebra
5. Comprobante digital + reseña verificada (solo tras pago real completado)

### Modo Vendedor / POS
1. POS rápido: seleccionar productos o capturar monto → QR CoDi al instante
2. Finanzas automáticas: cada webhook suma al ingreso del día sin anotar nada
3. Gestión de catálogo (categorías + productos)
4. Historial de cobros y solicitudes de ticket/comprobante

---

## 4. Arquitectura técnica

```
┌─────────────────────────────────┐
│   Flutter Web (Vercel / Render) │  ← frontend
│   flutter_map · qr_flutter      │
│   supabase_flutter · Gemini     │
└────────────────┬────────────────┘
                 │ HTTP
┌────────────────▼────────────────┐
│   Backend Node.js/Express       │  ← guarda API key de Pey
│   POST /codi/generar-qr         │
│   POST /webhook/pey             │  ← recibe y valida firma
└────────────────┬────────────────┘
                 │
┌────────────────▼────────────────┐
│   Supabase (PostgreSQL)         │
│   + PostGIS para mapa           │
└─────────────────────────────────┘
                 │
┌────────────────▼────────────────┐
│   API Pey (api.pey.mx)          │
│   CoDi QR · webhooks            │
└─────────────────────────────────┘
```

---

## 5. Esquema de base de datos (Supabase)

```sql
profiles       (id, nombre, created_at)
empresas       (id, owner_id, nombre, tipo, direccion, ubicacion[PostGIS],
                is_published, created_at)
categorias     (id, empresa_id, nombre, orden)
productos      (id, categoria_id, nombre, descripcion, precio, emoji)
pedidos        (id, empresa_id, comprador_id, total, estado, created_at)
               -- estado: pendiente | pagado | cancelado
pedido_items   (id, pedido_id, producto_id, cantidad, precio_unit)
pagos_codi     (id, pedido_id, pey_referencia, qr_payload, estado,
                webhook_recibido_at, idempotency_key)
               -- idempotency_key evita aplicar dos veces el mismo webhook
resenas        (id, empresa_id, comprador_id, pago_codi_id, texto, estrellas,
                created_at)
               -- solo se puede crear si pago_codi_id existe y está pagado
```

---

## 6. Integración Pey / CoDi

### Generar QR (backend → Pey)
```
POST https://api.pey.mx/codi/qr
Headers: Authorization: Bearer {PEY_API_KEY}
Body: { monto, concepto, referencia_interna, webhook_url }
```

### Recibir webhook (Pey → backend)
```
POST /webhook/pey
Validar header: webhook-signature  (HMAC-SHA256 con PEY_WEBHOOK_SECRET)
Evento: codi.qr.payment_received
Acción: UPDATE pagos_codi SET estado='pagado' WHERE idempotency_key = ?
        UPDATE pedidos SET estado='pagado'
        Notificar al frontend vía Supabase Realtime
```

**Regla de oro:** El webhook puede llegar más de una vez. Siempre verificar `idempotency_key` antes de sumar al ingreso.

---

## 7. Tareas — Orden de ejecución

### 🔴 HOY (9 dic) — Antes de dormir
- [ ] **H.1** Crear cuenta en `pey.build` y postular el proyecto (nombre: Xolore, descripción breve, integrantes) — **vence mañana 10 dic 23:59**
- [ ] **H.2** Crear repo nuevo `xolore` en GitHub (copiar base de corbro/deredo)
- [ ] **H.3** Conseguir credenciales de Pey: `PEY_API_KEY` y `PEY_WEBHOOK_SECRET`

### Fase 1 — Backend + Pey (10-11 dic)
- [ ] **1.1** Crear proyecto Node.js/Express mínimo con dos rutas: `POST /codi/generar-qr` y `POST /webhook/pey`
- [ ] **1.2** Conectar `POST /codi/generar-qr` → `api.pey.mx/codi/qr`
- [ ] **1.3** Validar firma HMAC en webhook y actualizar estado en Supabase
- [ ] **1.4** Manejar idempotencia (no sumar dos veces el mismo pago)
- [ ] **1.5** Desplegar backend en Render/Railway con URL pública HTTPS
- [ ] **1.6** Probar con `$0.01 MXN` de punta a punta

### Fase 2 — Infraestructura Flutter + Supabase (10-11 dic)
- [ ] **2.1** Crear proyecto Supabase, activar PostGIS, crear las 8 tablas
- [ ] **2.2** Configurar RLS básico
- [ ] **2.3** Reemplazar `google_maps_flutter` por `flutter_map` + OpenStreetMap (funciona en web sin API key de Google Maps)
- [ ] **2.4** Agregar `supabase_flutter`, `flutter_map`, `qr_flutter` al `pubspec.yaml`
- [ ] **2.5** Inicializar Supabase en `main.dart`
- [ ] **2.6** Renombrar app a **Xolore** (título, manifest, íconos)

### Fase 3 — Autenticación (11 dic)
- [ ] **3.1** Login con Supabase Auth (`signInWithPassword`)
- [ ] **3.2** Registro (`signUp` → crea registro en `profiles`)
- [ ] **3.3** Sesión persistente con `onAuthStateChange`
- [ ] **3.4** Guardar `user.id` en `AuthNotifier`

### Fase 4 — Negocios demo + Mapa (11 dic)
- [ ] **4.1** Insertar 3-5 negocios de ejemplo en Supabase (nunca aparece vacío)
- [ ] **4.2** `recommendations_screen`: query PostGIS para negocios cercanos
- [ ] **4.3** `map_screen`: marcadores con `flutter_map`
- [ ] **4.4** Filtros por categoría funcionales

### Fase 5 — Catálogo + Bot (11-12 dic)
- [ ] **5.1** Vista de detalle de negocio con catálogo desde Supabase
- [ ] **5.2** Bot asistente con contexto del negocio (Gemini ya funciona)
- [ ] **5.3** Carrito básico (estado local con Riverpod)

### Fase 6 — Cobro QR CoDi (12 dic) ← núcleo del hackatón
- [ ] **6.1** Modo Comprador: botón "Pagar" → llama backend → muestra QR
- [ ] **6.2** Polling o Supabase Realtime para detectar pago confirmado
- [ ] **6.3** Pantalla "¡Pago confirmado!" con Xolo alebrije
- [ ] **6.4** Generar comprobante digital
- [ ] **6.5** Habilitar reseña tras pago confirmado

### Fase 7 — POS Vendedor (12 dic)
- [ ] **7.1** POS: seleccionar productos → total → generar QR CoDi
- [ ] **7.2** Webhook suma automáticamente al ingreso del día
- [ ] **7.3** Vista de finanzas: ingresos del día + historial de cobros

### Fase 8 — Demo pública + Entrega (12-13 dic)
- [ ] **8.1** `flutter build web --release` y desplegar en Vercel/Firebase Hosting
- [ ] **8.2** Verificar flujo completo de punta a punta en la URL pública
- [ ] **8.3** Grabar video demo (opcional pero valorado)
- [ ] **8.4** Subir en `pey.build` con link de demo, repo y descripción final

### Fase 9 — Post-hackatón (escalar el producto)
- [ ] **9.1** Ilustraciones oficiales del Xolo (florecitas y alebrije)
- [ ] **9.2** Paleta de color oficial con alebrije
- [ ] **9.3** Splash screen + onboarding (elegir Comprador o Vendedor)
- [ ] **9.4** Vista Clara / Letra Grande (accesibilidad)
- [ ] **9.5** Pre-facturación / ticket sin timbrado SAT complejo
- [ ] **9.6** Modo oscuro

---

## 8. Estado actual

```
Postulación pey.build  ░░░░░░░░░░  0%  ⚠️ URGENTE
Backend Pey/CoDi       ░░░░░░░░░░  0%
Supabase               ░░░░░░░░░░  0%
Flutter/Renombre       ▓░░░░░░░░░  10%  (UI base lista)
Autenticación          ▓░░░░░░░░░  10%  (UI lista, lógica vacía)
Mapa (flutter_map)     ░░░░░░░░░░  0%   (hay que cambiar de google_maps)
Catálogo + Bot         ▓▓░░░░░░░░  20%  (Gemini funciona, catálogo vacío)
Cobro QR CoDi          ░░░░░░░░░░  0%
POS Vendedor           ▓░░░░░░░░░  10%  (UI lista, sin datos)
Demo pública           ░░░░░░░░░░  0%
```

---

## 9. Decisiones tomadas

| Fecha | Decisión | Razón |
|---|---|---|
| 2026-12-09 | Supabase en lugar de Firestore | Datos relacionales + PostGIS para mapa |
| 2026-12-09 | Nombre: **Xolore** | Xolo + Store, fluido, suena a marca real |
| 2026-12-09 | Dos mascotas Xolo | Comprador = calma, Vendedor = energía artesanal |
| 2026-12-09 | `flutter_map` en lugar de `google_maps_flutter` | Web nativo, sin API key de Google Maps, OpenStreetMap gratis |
| 2026-12-09 | Backend Node.js separado | La API key de Pey nunca llega al cliente Flutter |
| 2026-12-09 | Idempotencia en webhooks | Un pago no puede sumarse dos veces aunque Pey reintente |
| 2026-12-09 | Eliminados `api_service.dart` y `google_cloud_service.dart` | Eran código generado sin backend real |
