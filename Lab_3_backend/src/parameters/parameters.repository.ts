import { Inject, Injectable } from '@nestjs/common';
import type { Pool, RowDataPacket } from 'mysql2/promise';
import { MYSQL_POOL } from '../database/database.module.js';
import { readProcedure, writeProcedure } from '../database/mysql-procedure.js';

export interface ParameterInput {
  shortName: string;
  name: string;
  unitId: number | null;
  typeId: number;
}

@Injectable()
export class ParametersRepository {
  constructor(@Inject(MYSQL_POOL) private readonly pool: Pool) {}

  async getGlobalParameters() {
    const [rows] = await this.pool.execute<RowDataPacket[]>(
      `SELECT p.ID_PARAM, p.SHORT_NAME, p.NAME,
              u.SHORT_NAME AS UM_NAME, c.NAME AS TYPE_NAME, p.ID_TYPE
       FROM PARAMETER p
       LEFT JOIN UNITS_OF_MEASURE u ON p.ID_UM = u.ID_UM
       LEFT JOIN PRODUCT_CLASSIFIER c ON p.ID_TYPE = c.ID_CLASSIFIER
       ORDER BY p.ID_PARAM ASC`,
    );
    return rows;
  }

  getClassesWithParameters() {
    return readProcedure(this.pool, 'CALL GET_CLASSES_WITH_PARAMS()');
  }

  getClassParameters(classId: number) {
    return readProcedure(this.pool, 'CALL GET_CLASS_PARAMS(?)', [classId]);
  }

  getAggregateComponents(aggregateId: number) {
    return readProcedure(this.pool, 'CALL GET_AGGREGATE_COMPONENTS(?)', [
      aggregateId,
    ]);
  }

  addParameter({ shortName, name, unitId, typeId }: ParameterInput) {
    return writeProcedure(this.pool, 'CALL ADD_PARAMETER(?, ?, ?, ?)', [
      shortName,
      name,
      unitId,
      typeId,
    ]);
  }

  bindParameter(
    classId: number,
    parameterId: number,
    minValue: number | null,
    maxValue: number | null,
  ) {
    return writeProcedure(
      this.pool,
      'CALL BIND_AND_INIT_PARAM_TO_CLASS(?, ?, ?, ?)',
      [classId, parameterId, minValue, maxValue],
    );
  }

  inheritParameters(parentClassId: number, childClassId: number) {
    return writeProcedure(this.pool, 'CALL INHERIT_CLASS_PARAMS(?, ?)', [
      parentClassId,
      childClassId,
    ]);
  }

  swapParameters(
    classId: number,
    firstParameterId: number,
    secondParameterId: number,
  ) {
    return writeProcedure(this.pool, 'CALL SWAP_CLASS_PARAM_SORT(?, ?, ?)', [
      classId,
      firstParameterId,
      secondParameterId,
    ]);
  }

  unbindParameter(classId: number, parameterId: number, cascade: boolean) {
    const sql = cascade
      ? 'CALL DEL_CLASS_PARAM_CASCADE(?, ?)'
      : 'CALL DEL_CLASS_PARAM_SAFE(?, ?)';
    return writeProcedure(this.pool, sql, [classId, parameterId]);
  }

  deleteParameter(parameterId: number) {
    return writeProcedure(this.pool, 'CALL DEL_PARAMETER(?)', [parameterId]);
  }

  addAggregateComponent(aggregateId: number, childId: number) {
    return writeProcedure(this.pool, 'CALL ADD_AGGREGATE_COMPONENT(?, ?)', [
      aggregateId,
      childId,
    ]);
  }
}
