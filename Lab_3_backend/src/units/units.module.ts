import { Module } from '@nestjs/common';
import { DatabaseModule } from '../database/database.module.js';
import { UnitsController } from './units.controller.js';
import { UnitsRepository } from './units.repository.js';
import { UnitsService } from './units.service.js';

@Module({
  imports: [DatabaseModule],
  controllers: [UnitsController],
  providers: [UnitsRepository, UnitsService],
})
export class UnitsModule {}
