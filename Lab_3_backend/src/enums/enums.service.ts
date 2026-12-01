import { Injectable } from '@nestjs/common';
import { EnumsRepository } from './enums.repository.js';
import type { EnumValueInput } from './enums.repository.js';

@Injectable()
export class EnumsService {
  constructor(private readonly repository: EnumsRepository) {}

  async getEnumValues(enumId: number) {
    return enumId === 0 ? [] : this.repository.getEnumValues(enumId);
  }

  getDictionaries() {
    return this.repository.getDictionaries();
  }

  addEnumValue(
    enumId: number,
    shortName: string | null,
    input: EnumValueInput,
  ) {
    return this.repository.addEnumValue(enumId, shortName, input);
  }

  editEnumValue(positionId: number, input: EnumValueInput) {
    return this.repository.editEnumValue(positionId, input);
  }

  swapEnumValues(firstId: number, secondId: number) {
    return this.repository.swapEnumValues(firstId, secondId);
  }

  deleteEnumValue(positionId: number) {
    return this.repository.deleteEnumValue(positionId);
  }

  clearEnumValues(enumId: number) {
    return this.repository.clearEnumValues(enumId);
  }
}
