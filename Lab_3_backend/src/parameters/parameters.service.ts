import { Injectable } from '@nestjs/common';
import { ParametersRepository } from './parameters.repository.js';
import type { ParameterInput } from './parameters.repository.js';

@Injectable()
export class ParametersService {
  constructor(private readonly repository: ParametersRepository) {}

  getGlobalParameters() {
    return this.repository.getGlobalParameters();
  }

  getClassesWithParameters() {
    return this.repository.getClassesWithParameters();
  }

  getClassParameters(classId: number) {
    return this.repository.getClassParameters(classId);
  }

  getAggregateComponents(aggregateId: number) {
    return this.repository.getAggregateComponents(aggregateId);
  }

  addParameter(input: ParameterInput) {
    return this.repository.addParameter(input);
  }

  bindParameter(
    classId: number,
    parameterId: number,
    minValue: number | null,
    maxValue: number | null,
  ) {
    return this.repository.bindParameter(
      classId,
      parameterId,
      minValue,
      maxValue,
    );
  }

  inheritParameters(parentClassId: number, childClassId: number) {
    return this.repository.inheritParameters(parentClassId, childClassId);
  }

  swapParameters(
    classId: number,
    firstParameterId: number,
    secondParameterId: number,
  ) {
    return this.repository.swapParameters(
      classId,
      firstParameterId,
      secondParameterId,
    );
  }

  unbindParameter(classId: number, parameterId: number, cascade: boolean) {
    return this.repository.unbindParameter(classId, parameterId, cascade);
  }

  deleteParameter(parameterId: number) {
    return this.repository.deleteParameter(parameterId);
  }

  addAggregateComponent(aggregateId: number, childId: number) {
    return this.repository.addAggregateComponent(aggregateId, childId);
  }
}
