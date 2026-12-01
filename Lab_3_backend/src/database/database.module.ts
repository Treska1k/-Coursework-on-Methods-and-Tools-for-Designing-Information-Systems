import { Inject, Module } from '@nestjs/common';
import type { OnApplicationShutdown } from '@nestjs/common';
import { createPool } from 'mysql2/promise';
import type { Pool } from 'mysql2/promise';

export const MYSQL_POOL = Symbol('MYSQL_POOL');

@Module({
  providers: [
    {
      provide: MYSQL_POOL,
      useFactory: (): Pool => {
        const port = Number(process.env.DB_PORT ?? 3306);
        if (!Number.isInteger(port) || port < 1 || port > 65535) {
          throw new Error('DB_PORT должен быть целым числом от 1 до 65535');
        }

        return createPool({
          host: process.env.DB_HOST ?? '127.0.0.1',
          port,
          database: process.env.DB_NAME ?? 'amd_classifier',
          user: process.env.DB_USER ?? 'root',
          password: process.env.DB_PASSWORD ?? '1234',
          charset: 'utf8mb4',
        });
      },
    },
  ],
  exports: [MYSQL_POOL],
})
export class DatabaseModule implements OnApplicationShutdown {
  constructor(@Inject(MYSQL_POOL) private readonly pool: Pool) {}

  async onApplicationShutdown(): Promise<void> {
    await this.pool.end();
  }
}
