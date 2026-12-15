import type { NextFunction, Request, Response } from 'express';

// NOTA: limitador en memoria POR PROCESO. El estado (Map) se resetea al
// reiniciar el servidor y NO se comparte entre réplicas: si algún día hay más
// de una instancia detrás de un balanceador, cada una lleva su propio conteo.
// Para límites globales reales habría que mover este estado a Redis (o similar).

export type OpcionesRateLimit = {
  limitePorMinuto: number;
  limiteDiarioPorIp: number;
  limiteDiarioGlobal: number;
};

type Entrada = { conteo: number; expira: number };

const MINUTO_MS = 60_000;
const DIA_MS = 86_400_000;
const MENSAJE_LIMITE = 'Demasiadas solicitudes. Espera un momento e inténtalo de nuevo.';

export function crearRateLimit({ limitePorMinuto, limiteDiarioPorIp, limiteDiarioGlobal }: OpcionesRateLimit) {
  const porIpMinuto = new Map<string, Entrada>();
  const porIpDia = new Map<string, Entrada>();
  const globalDia: Entrada = { conteo: 0, expira: 0 };

  // Obtiene (o crea) la entrada de una ventana fija alineada al epoch.
  const registrar = (mapa: Map<string, Entrada>, clave: string, ventanaMs: number, ahora: number): Entrada => {
    const existente = mapa.get(clave);
    if (!existente || existente.expira <= ahora) {
      const nueva: Entrada = { conteo: 0, expira: ahora - (ahora % ventanaMs) + ventanaMs };
      mapa.set(clave, nueva);
      return nueva;
    }
    return existente;
  };

  // Limpia entradas vencidas en cada llamada para que el Map no crezca sin control.
  const limpiar = (mapa: Map<string, Entrada>, ahora: number) => {
    for (const [clave, entrada] of mapa) if (entrada.expira <= ahora) mapa.delete(clave);
  };

  return (req: Request, res: Response, next: NextFunction) => {
    const ahora = Date.now();
    limpiar(porIpMinuto, ahora);
    limpiar(porIpDia, ahora);

    const ip = req.ip ?? 'desconocida';

    const minuto = registrar(porIpMinuto, ip, MINUTO_MS, ahora);
    minuto.conteo += 1;
    const diaIp = registrar(porIpDia, ip, DIA_MS, ahora);
    diaIp.conteo += 1;
    if (globalDia.expira <= ahora) {
      globalDia.conteo = 0;
      globalDia.expira = ahora - (ahora % DIA_MS) + DIA_MS;
    }
    globalDia.conteo += 1;

    const ventanasExcedidas: Entrada[] = [];
    if (minuto.conteo > limitePorMinuto) ventanasExcedidas.push(minuto);
    if (diaIp.conteo > limiteDiarioPorIp) ventanasExcedidas.push(diaIp);
    if (globalDia.conteo > limiteDiarioGlobal) ventanasExcedidas.push(globalDia);

    if (ventanasExcedidas.length) {
      // Se espera hasta que se reinicie la ventana más lejana entre las excedidas.
      const esperarMs = Math.max(...ventanasExcedidas.map((entrada) => entrada.expira - ahora));
      res.setHeader('Retry-After', String(Math.max(1, Math.ceil(esperarMs / 1000))));
      res.status(429).json({ error: MENSAJE_LIMITE });
      return;
    }

    next();
  };
}
