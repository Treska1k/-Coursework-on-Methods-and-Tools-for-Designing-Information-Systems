import { Module } from '@nestjs/common';
import { DatabaseModule } from '../database/database.module.js';
import { EnumsController } from './enums.controller.js';
import { EnumsRepository } from './enums.repository.js';
import { EnumsService } from './enums.service.js';

@Module({
  imports: [DatabaseModule],
  controllers: [EnumsController],
  providers: [EnumsRepository, EnumsService],
  exports: [EnumsService],
})
export class EnumsModule {}
