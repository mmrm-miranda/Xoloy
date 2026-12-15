import express from 'express';
import cors from 'cors';
import { config } from './config.js';
import catalogRoutes from './routes/catalog.routes.js';
import assistantRoutes from './routes/assistant.routes.js';
import paymentRoutes from './routes/payments.routes.js';
import webhookRoutes from './routes/webhook.routes.js';
import businessRoutes from './routes/business.routes.js';
import { errorHandler, notFound } from './lib/errors.js';

const app = express();
app.disable('x-powered-by');
// Respeta X-Forwarded-For cuando el backend está detrás de un proxy (rate limit por IP).
app.set('trust proxy', config.trustProxy);
app.use(cors({ origin: config.frontendOrigin === '*' ? true : config.frontendOrigin }));
// El webhook usa el cuerpo exacto para comprobar HMAC: debe ir antes de express.json().
app.use('/api', webhookRoutes);
app.use(express.json({ limit: '1mb' }));
app.get('/health', (_req, res) => res.json({ ok: true }));
app.use('/api', catalogRoutes, assistantRoutes, paymentRoutes, businessRoutes);
app.use((_req, res) => notFound(res));
app.use(errorHandler);

app.listen(config.port, () => console.log(`Xolore backend escuchando en :${config.port}`));
