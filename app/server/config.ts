// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import 'dotenv/config';

export const config = {
  port: Number(process.env.PORT ?? 3000),
  useMocks: process.env.USE_MOCKS !== 'false',
  db: {
    server: process.env.DB_SERVER ?? 'localhost',
    port: Number(process.env.DB_PORT ?? 1433),
    database: process.env.DB_NAME ?? 'Hospital',
    user: process.env.DB_USER ?? '',
    password: process.env.DB_PASSWORD ?? '',
    trustServerCertificate: process.env.DB_TRUST_SERVER_CERTIFICATE !== 'false',
  },
};
