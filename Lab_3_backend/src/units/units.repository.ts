import { Inject, Injectable } from '@nestjs/common';
import type { Pool, RowDataPacket } from 'mysql2/promise';
import { MYSQL_POOL } from '../database/database.module.js';
import { writeProcedure } from '../database/mysql-procedure.js';

export interface UnitInput {
  code: string;
  shortName: string;
  name: string;
  baseUnitId: number | null;
  multiplier: string | null;
}

@Injectable()
export class UnitsRepository {
  constructor(@Inject(MYSQL_POOL) private readonly pool: Pool) {}

  async getUnits() {
    const [rows] = await this.pool.execute<RowDataPacket[]>(
      `SELECT ID_UM, CODE, SHORT_NAME, NAME, BASE_UM_ID, MULTIPLIER
       FROM UNITS_OF_MEASURE
       ORDER BY ID_UM ASC`,
    );
    return rows;
  }

  async getConversion(unitId: number): Promise<string | undefined> {
    const [rows] = await this.pool.execute<
      (RowDataPacket & { ConversionRule: string })[]
    >('SELECT GET_UM_CONVERSION(?) AS ConversionRule', [unitId]);
    return rows[0]?.ConversionRule;
  }

  addUnit({ code, shortName, name, baseUnitId, multiplier }: UnitInput) {
    return writeProcedure(this.pool, 'CALL ADD_UM(?, ?, ?, ?, ?)', [
      code,
      shortName,
      name,
      baseUnitId,
      multiplier,
    ]);
  }

  deleteUnit(unitId: number) {
    return writeProcedure(this.pool, 'CALL DEL_UM(?)', [unitId]);
  }
}
