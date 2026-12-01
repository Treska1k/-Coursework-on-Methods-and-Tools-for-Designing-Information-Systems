import { existsSync } from 'node:fs';
import { loadEnvFile } from 'node:process';
import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module.js';

async function bootstrap() {
  if (existsSync('.env')) {
    loadEnvFile();
  }

  const app = await NestFactory.create(AppModule);
  app.setGlobalPrefix('api');
  app.enableCors({
    origin: process.env.FRONTEND_ORIGIN ?? [
      'http://localhost:5173',
      'http://127.0.0.1:5173',
    ],
  });
  app.enableShutdownHooks();
  await app.listen(Number(process.env.PORT ?? 5000), '127.0.0.1');
}
await bootstrap();
