import { Module } from '@nestjs/common';
import { DatabaseModule } from '../database/database.module.js';
import { EnumsModule } from '../enums/enums.module.js';
import { ParametersModule } from '../parameters/parameters.module.js';
import { ClassesController } from './classes.controller.js';
import { ClassifierRepository } from './classifier.repository.js';
import { ClassifierService } from './classifier.service.js';
import { TreeController } from './tree.controller.js';

@Module({
  imports: [DatabaseModule, ParametersModule, EnumsModule],
  controllers: [TreeController, ClassesController],
  providers: [ClassifierRepository, ClassifierService],
})
export class ClassifierModule {}
