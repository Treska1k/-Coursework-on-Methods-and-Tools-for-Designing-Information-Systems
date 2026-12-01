import { Module } from '@nestjs/common';
import { ClassifierModule } from './classifier/classifier.module.js';
import { EnumsModule } from './enums/enums.module.js';
import { ParametersModule } from './parameters/parameters.module.js';
import { ProductsModule } from './products/products.module.js';
import { UnitsModule } from './units/units.module.js';

@Module({
  imports: [
    ClassifierModule,
    ProductsModule,
    ParametersModule,
    EnumsModule,
    UnitsModule,
  ],
})
export class AppModule {}
