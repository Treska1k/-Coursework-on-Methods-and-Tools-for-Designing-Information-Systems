import { Injectable, NotFoundException } from '@nestjs/common';
import { UnitsRepository } from './units.repository.js';
import type { UnitInput } from './units.repository.js';

@Injectable()
export class UnitsService {
  constructor(private readonly repository: UnitsRepository) {}

  getUnits() {
    return this.repository.getUnits();
  }

  async getConversion(unitId: number) {
    const rule = await this.repository.getConversion(unitId);
    if (rule === undefined) {
      throw new NotFoundException('ЕИ не найдена');
    }
    return rule;
  }

  addUnit(input: UnitInput) {
    return this.repository.addUnit(input);
  }

  deleteUnit(unitId: number) {
    return this.repository.deleteUnit(unitId);
  }
}
