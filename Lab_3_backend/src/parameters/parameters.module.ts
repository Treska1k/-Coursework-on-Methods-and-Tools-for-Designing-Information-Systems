import { Module } from '@nestjs/common';
import { DatabaseModule } from '../database/database.module.js';
import { ParametersController } from './parameters.controller.js';
import { ParametersRepository } from './parameters.repository.js';
import { ParametersService } from './parameters.service.js';

@Module({
  imports: [DatabaseModule],
  controllers: [ParametersController],
  providers: [ParametersRepository, ParametersService],
  exports: [ParametersService],
})
export class ParametersModule {}
