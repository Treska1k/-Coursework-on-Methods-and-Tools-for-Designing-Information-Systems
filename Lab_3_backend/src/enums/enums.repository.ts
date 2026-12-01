import { Inject, Injectable } from '@nestjs/common';
import type { Pool } from 'mysql2/promise';
import { MYSQL_POOL } from '../database/database.module.js';
import { readProcedure, writeProcedure } from '../database/mysql-procedure.js';

export interface EnumValueInput {
  name: string | null;
  doubleValue: number | null;
  intValue: number | null;
  picture: string | null;
}

@Injectable()
export class EnumsRepository {
  constructor(@Inject(MYSQL_POOL) private readonly pool: Pool) {}

  getEnumValues(enumId: number) {
    return readProcedure(this.pool, 'CALL GET_ENUM_LIST(?)', [enumId]);
  }

  getDictionaries() {
    return readProcedure(this.pool, 'CALL GET_CLASSES_WITH_ENUMS()');
  }

  addEnumValue(
    enumId: number,
    shortName: string | null,
    { name, doubleValue, intValue, picture }: EnumValueInput,
  ) {
    return writeProcedure(this.pool, 'CALL ADD_ENUM_VAL(?, ?, ?, ?, ?, ?)', [
      enumId,
      shortName,
      name,
      doubleValue,
      intValue,
      picture,
    ]);
  }

  editEnumValue(
    positionId: number,
    { name, doubleValue, intValue, picture }: EnumValueInput,
  ) {
    return writeProcedure(this.pool, 'CALL EDIT_ENUM_VAL(?, ?, ?, ?, ?)', [
      positionId,
      name,
      doubleValue,
      intValue,
      picture,
    ]);
  }

  swapEnumValues(firstId: number, secondId: number) {
    return writeProcedure(this.pool, 'CALL SWAP_ENUM_VAL(?, ?)', [
      firstId,
      secondId,
    ]);
  }

  deleteEnumValue(positionId: number) {
    return writeProcedure(this.pool, 'CALL DEL_ENUM_VAL(?)', [positionId]);
  }

  clearEnumValues(enumId: number) {
    return writeProcedure(this.pool, 'CALL CLEAR_ENUM_VALUES(?)', [enumId]);
  }
}
