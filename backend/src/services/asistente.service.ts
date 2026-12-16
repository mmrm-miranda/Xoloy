import { config } from '../config.js';
import { HttpError } from '../lib/errors.js';

export type IntentAsistente = 'chat_general' | 'chat_tienda' | 'registro_negocio';
export type MensajeAsistente = { rol: 'usuario' | 'asistente'; texto: string };
export type DatosNegocio = { nombre: string; tipo: string; direccion: string };
export type RespuestaAsistente = { respuesta: string; datosNegocio: DatosNegocio | null };

const TEXTO_POR_DEFECTO = 'Estoy aquí para ayudarte. ¿Qué te gustaría saber?';
const TEXTO_BLOQUEADO = 'No puedo ayudarte con eso. ¿Probamos otra pregunta?';
const MENSAJE_NO_DISPONIBLE = 'El asistente no está disponible en este momento';

// Prompts FIJOS en el servidor: el cliente nunca envía instrucciones de sistema.
const PROMPTS: Record<IntentAsistente, string> = {
  chat_general:
    'Eres Xolito, el asistente de Xoloy, un directorio de comercio local en México. ' +
    'Hablas con un comprador. Respondes siempre en español, de forma concisa (máximo 3 frases), amable y útil. ' +
    'Ayudas con dudas sobre comercios locales, productos, pedidos y el uso de la plataforma. ' +
    'Si te preguntan algo fuera de ese alcance, redirige la conversación con amabilidad. ' +
    'No inventes datos de negocios ni precios que no conoces.',
  chat_tienda:
    'Eres Xolito, el asistente de Xoloy, un directorio de comercio local en México. ' +
    'Ahora hablas con el dueño o encargado de un negocio registrado en la plataforma, no con un comprador. ' +
    'Respondes siempre en español, de forma concisa (máximo 3 frases), con tono cercano y práctico. ' +
    'Ayudas con dudas de cómo usar Xoloy para vender: cargar o editar productos del catálogo, cobrar con el ' +
    'punto de venta (QR de CoDi), entender el estado de sus ventas y resolver dudas operativas del negocio. ' +
    'Si te preguntan algo fuera de ese alcance, redirige la conversación con amabilidad. ' +
    'No inventes datos, ventas ni cifras del negocio que no conoces.',
  registro_negocio:
    'Eres el asistente de alta de negocios de Xoloy. Tu tarea es recopilar el nombre del negocio, ' +
    'el tipo de negocio y la dirección. Pregunta de uno en uno, con un tono cálido y muy breve. ' +
    'Cuando tengas los tres datos, repítelos para confirmar. Responde siempre en español.',
};

// Esquema JSON que el modelo debe respetar en el intent de registro.
// Se envía como responseJsonSchema (responseSchema está deprecado).
const ESQUEMA_NEGOCIO = {
  type: 'object',
  properties: {
    nombre: { type: 'string' },
    tipo: { type: 'string' },
    direccion: { type: 'string' },
  },
  required: ['nombre', 'tipo', 'direccion'],
};

// Motivos de finishReason que indican que el proveedor filtró la respuesta.
const MOTIVOS_BLOQUEO = new Set(['SAFETY', 'RECITATION', 'PROHIBITED_CONTENT', 'BLOCKLIST', 'SPII', 'IMAGE_SAFETY']);

type GeminiPart = { text?: string };
type GeminiCandidate = { content?: { parts?: GeminiPart[] }; finishReason?: string };
type GeminiUsage = { promptTokenCount?: number; candidatesTokenCount?: number; totalTokenCount?: number };
type GeminiResponse = {
  candidates?: GeminiCandidate[];
  promptFeedback?: { blockReason?: string };
  usageMetadata?: GeminiUsage;
};

export function estaDisponible(): boolean {
  return config.geminiApiKey.trim().length > 0;
}

/**
 * Normaliza la conversación antes de enviarla al proveedor:
 * 1. Descarta los turnos iniciales de rol 'asistente' (el modelo necesita empezar con usuario).
 * 2. Colapsa turnos consecutivos del mismo rol uniendo sus textos.
 * 3. Exige que el último turno sea de usuario; si no, la solicitud es inválida.
 */
export function normalizarConversacion(mensajes: MensajeAsistente[]): MensajeAsistente[] {
  const sinEncabezado = [...mensajes];
  while (sinEncabezado.length && sinEncabezado[0].rol === 'asistente') sinEncabezado.shift();

  const colapsados: MensajeAsistente[] = [];
  for (const mensaje of sinEncabezado) {
    const ultimo = colapsados[colapsados.length - 1];
    if (ultimo && ultimo.rol === mensaje.rol) ultimo.texto = `${ultimo.texto}\n${mensaje.texto}`;
    else colapsados.push({ ...mensaje });
  }

  if (!colapsados.length || colapsados[colapsados.length - 1].rol !== 'usuario') {
    throw new HttpError(400, 'Solicitud inválida');
  }
  return colapsados;
}

function leerDatosNegocio(texto: string): DatosNegocio | null {
  let crudo: unknown;
  try {
    crudo = JSON.parse(texto);
  } catch {
    return null;
  }
  if (typeof crudo !== 'object' || crudo === null) return null;
  const { nombre, tipo, direccion } = crudo as Record<string, unknown>;
  if (typeof nombre !== 'string' || typeof tipo !== 'string' || typeof direccion !== 'string') return null;

  const datos: DatosNegocio = { nombre: nombre.trim(), tipo: tipo.trim(), direccion: direccion.trim() };
  // Incompleto (algún campo vacío) o excede longitudes: se descarta completo, nunca a medias.
  if (!datos.nombre || !datos.tipo || !datos.direccion) return null;
  if (datos.nombre.length > 120 || datos.tipo.length > 60 || datos.direccion.length > 200) return null;
  return datos;
}

function construirGenerationConfig(intent: IntentAsistente): Record<string, unknown> {
  const generationConfig: Record<string, unknown> = { maxOutputTokens: 400 };
  if (intent === 'registro_negocio') {
    generationConfig.responseMimeType = 'application/json';
    generationConfig.responseJsonSchema = ESQUEMA_NEGOCIO;
  }
  return generationConfig;
}

export async function responder({ intent, mensajes }: { intent: IntentAsistente; mensajes: MensajeAsistente[] }): Promise<RespuestaAsistente> {
  // La validación va antes de comprobar la disponibilidad para que una
  // conversación inválida devuelva 400 aunque no haya clave configurada.
  const conversacion = normalizarConversacion(mensajes);
  if (!estaDisponible()) throw new HttpError(503, 'El asistente no está disponible en este entorno');

  const inicio = Date.now();
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(config.geminiModel)}:generateContent`;
  const cuerpoPeticion = {
    systemInstruction: { parts: [{ text: PROMPTS[intent] }] },
    contents: conversacion.map((mensaje) => ({
      role: mensaje.rol === 'usuario' ? 'user' : 'model',
      parts: [{ text: mensaje.texto }],
    })),
    generationConfig: construirGenerationConfig(intent),
  };

  let response: Response;
  try {
    response = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'x-goog-api-key': config.geminiApiKey },
      body: JSON.stringify(cuerpoPeticion),
      signal: AbortSignal.timeout(config.geminiTimeoutMs),
    });
  } catch {
    console.error(`ASISTENTE_ERROR intent=${intent} mensajes=${conversacion.length} ms=${Date.now() - inicio} motivo=red/timeout`);
    throw new HttpError(502, MENSAJE_NO_DISPONIBLE);
  }

  if (!response.ok) {
    console.error(`ASISTENTE_ERROR intent=${intent} mensajes=${conversacion.length} ms=${Date.now() - inicio} status=${response.status}`);
    throw new HttpError(502, MENSAJE_NO_DISPONIBLE);
  }

  let cuerpo: GeminiResponse;
  try {
    cuerpo = (await response.json()) as GeminiResponse;
  } catch {
    console.error(`ASISTENTE_ERROR intent=${intent} mensajes=${conversacion.length} ms=${Date.now() - inicio} motivo=json-invalido`);
    throw new HttpError(502, MENSAJE_NO_DISPONIBLE);
  }

  const latencia = Date.now() - inicio;
  const usage = cuerpo.usageMetadata;

  // El prompt o parte de la respuesta fue filtrada por el proveedor.
  if (cuerpo.promptFeedback?.blockReason) {
    console.log(`ASISTENTE_BLOQUEADO intent=${intent} mensajes=${conversacion.length} ms=${latencia} motivo=${cuerpo.promptFeedback.blockReason}`);
    return { respuesta: TEXTO_BLOQUEADO, datosNegocio: null };
  }

  const candidato = cuerpo.candidates?.[0];
  if (!candidato) {
    console.error(`ASISTENTE_ERROR intent=${intent} mensajes=${conversacion.length} ms=${latencia} motivo=sin-candidates`);
    throw new HttpError(502, MENSAJE_NO_DISPONIBLE);
  }

  if (candidato.finishReason && MOTIVOS_BLOQUEO.has(candidato.finishReason)) {
    console.log(`ASISTENTE_BLOQUEADO intent=${intent} mensajes=${conversacion.length} ms=${latencia} finish=${candidato.finishReason}`);
    return { respuesta: TEXTO_BLOQUEADO, datosNegocio: null };
  }

  console.log(
    `ASISTENTE_OK intent=${intent} mensajes=${conversacion.length} ms=${latencia} finish=${candidato.finishReason ?? 'n/a'} ` +
      `tokens=${usage?.totalTokenCount ?? 0} promptTokens=${usage?.promptTokenCount ?? 0} respuestaTokens=${usage?.candidatesTokenCount ?? 0}`,
  );

  const texto = (candidato.content?.parts ?? []).map((part) => part.text ?? '').join('').trim();
  const respuesta = texto || TEXTO_POR_DEFECTO;
  const datosNegocio = intent === 'registro_negocio' ? leerDatosNegocio(texto) : null;

  return { respuesta, datosNegocio };
}
