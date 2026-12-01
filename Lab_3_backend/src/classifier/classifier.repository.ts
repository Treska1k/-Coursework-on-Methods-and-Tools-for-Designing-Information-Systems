import { Inject, Injectable } from '@nestjs/common';
import type { Pool, RowDataPacket } from 'mysql2/promise';
import { MYSQL_POOL } from '../database/database.module.js';
import { readProcedure, writeProcedure } from '../database/mysql-procedure.js';

export interface ClassInput {
  unitId: number | null;
  shortName: string;
  name: string;
}

export interface ClassInfo {
  NAME: string;
  SHORT_NAME: string;
}

@Injectable()
export class ClassifierRepository {
  constructor(@Inject(MYSQL_POOL) private readonly pool: Pool) {}

  async findRootId(): Promise<number | undefined> {
    const [rows] = await this.pool.execute<
      (RowDataPacket & { ID_CLASSIFIER: number })[]
    >(`SELECT ID_CLASSIFIER FROM PRODUCT_CLASSIFIER
       WHERE MAIN_CLASSIFIER IS NULL LIMIT 1`);

    return rows[0]?.ID_CLASSIFIER;
  }

  getTree(rootId: number) {
    return readProcedure(this.pool, 'CALL GET_FULL_TREE(?)', [rootId]);
  }

  async findClass(classId: number): Promise<ClassInfo | undefined> {
    const [rows] = await this.pool.execute<(RowDataPacket & ClassInfo)[]>(
      `SELECT NAME, SHORT_NAME FROM PRODUCT_CLASSIFIER
       WHERE ID_CLASSIFIER = ?`,
      [classId],
    );

    return rows[0];
  }

  async getChildren(parentId: number | null) {
    const [rows] = await this.pool.execute<RowDataPacket[]>(
      `SELECT ID_CLASSIFIER, SHORT_NAME, NAME, SORT_ORDER
       FROM PRODUCT_CLASSIFIER
       WHERE MAIN_CLASSIFIER <=> ?
       ORDER BY SORT_ORDER ASC`,
      [parentId],
    );

    return rows;
  }

  getParents(classId: number) {
    return readProcedure(this.pool, 'CALL GET_CLASS_PARENTS(?)', [classId]);
  }

  getTerminalClasses(classId: number) {
    return readProcedure(this.pool, 'CALL GET_TERMINAL_CLASSES(?)', [classId]);
  }

  getClassProducts(classId: number) {
    return readProcedure(this.pool, 'CALL GET_CLASS_PRODUCTS_WITH_PARAMS(?)', [
      classId,
    ]);
  }

  addClass(parentId: number | null, input: ClassInput) {
    return writeProcedure(this.pool, 'CALL ADD_CLASS(?, ?, ?, ?)', [
      parentId,
      input.unitId,
      input.shortName,
      input.name,
    ]);
  }

  moveClass(classId: number, parentId: number | null) {
    return writeProcedure(this.pool, 'CALL MOVE_CLASS(?, ?)', [
      classId,
      parentId,
    ]);
  }

  swapClasses(firstId: number, secondId: number) {
    return writeProcedure(this.pool, 'CALL SWAP_SORT_ORDER(?, ?)', [
      firstId,
      secondId,
    ]);
  }

  splitClass(classId: number, first: ClassInput, second: ClassInput) {
    return writeProcedure(this.pool, 'CALL SPLIT_CLASS(?, ?, ?, ?, ?, ?, ?)', [
      classId,
      first.unitId,
      first.shortName,
      first.name,
      second.unitId,
      second.shortName,
      second.name,
    ]);
  }

  deleteClass(classId: number, cascade: boolean) {
    const sql = cascade ? 'CALL CASCADE_DELETE_CLASS(?)' : 'CALL DEL_CLASS(?)';
    return writeProcedure(this.pool, sql, [classId]);
  }
}
