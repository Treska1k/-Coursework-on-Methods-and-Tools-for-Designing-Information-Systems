import { Inject, Injectable } from '@nestjs/common';
import type {
  Pool,
  PoolConnection,
  ProcedureCallPacket,
  RowDataPacket,
} from 'mysql2/promise';
import { MYSQL_POOL } from '../database/database.module.js';

export interface ProductInfo {
  ID_PRODUCT: number;
  ID_CLASS: number;
  NAME: string;
  ARTICLE: string;
  ID_UM: number;
  UM_NAME: string;
}

type SqlValue = number | string | null;

interface ProductParameterKey {
  productId: number;
  parameterId: number;
}

export interface ProductParameterInput extends ProductParameterKey {
  integerValue: number | null;
  decimalValue: number | null;
  textValue: string | null;
  enumPositionId: number | null;
}

@Injectable()
export class ProductsRepository {
  constructor(@Inject(MYSQL_POOL) private readonly pool: Pool) {}

  private async readProcedure(sql: string, values: SqlValue[]) {
    const [result] = await this.pool.execute<ProcedureCallPacket>(sql, values);
    return Array.isArray(result) ? result.filter(Array.isArray).flat() : [];
  }

  private async writeProcedure(
    sql: string,
    values: SqlValue[],
    parameter?: ProductParameterKey,
  ): Promise<string | undefined> {
    const connection = await this.pool.getConnection();

    try {
      await connection.beginTransaction();
      const isConfigurationParameter =
        parameter !== undefined &&
        (await this.isConfigurationParameter(connection, parameter));
      if (isConfigurationParameter) {
        // SET_VARIANT_CONFIG_PARAM сама начинает и завершает транзакцию.
        await connection.commit();
      }

      const [result] = await connection.execute<ProcedureCallPacket>(
        isConfigurationParameter
          ? 'CALL SET_VARIANT_CONFIG_PARAM(?, ?, ?, ?, ?, ?)'
          : sql,
        values,
      );
      if (!isConfigurationParameter) {
        await connection.commit();
      }

      if (Array.isArray(result)) {
        const rows = result.filter(Array.isArray);
        const message: unknown = rows.findLast(
          (set) => typeof set[0]?.Result === 'string',
        )?.[0]?.Result;
        return typeof message === 'string' ? message : undefined;
      }
    } catch (error) {
      try {
        await connection.rollback();
      } catch (rollbackError) {
        connection.destroy();
        throw new AggregateError(
          [error, rollbackError],
          'Не удалось откатить транзакцию',
        );
      }
      throw error;
    } finally {
      connection.release();
    }
  }

  private async isConfigurationParameter(
    connection: PoolConnection,
    { productId, parameterId }: ProductParameterKey,
  ): Promise<boolean> {
    // В схемах до работы 2.3 у строки PRODUCT ещё нет полей конфигурации.
    const [products] = await connection.execute<
      (RowDataPacket & {
        CONFIG_TYPE?: string;
        CONFIG_TEMPLATE_ID?: number | null;
      })[]
    >('SELECT * FROM PRODUCT WHERE ID_PRODUCT = ? FOR UPDATE', [productId]);
    const product = products[0];
    if (
      product?.CONFIG_TYPE !== 'VARIANT' ||
      product.CONFIG_TEMPLATE_ID == null
    ) {
      return false;
    }

    // Изменение параметров конфигурации также блокирует типовое изделие.
    await connection.execute(
      'SELECT ID_PRODUCT FROM PRODUCT WHERE ID_PRODUCT = ? FOR UPDATE',
      [product.CONFIG_TEMPLATE_ID],
    );
    const [parameters] = await connection.execute<RowDataPacket[]>(
      `SELECT ID_PARAM FROM PRODUCT_CONFIG_PARAMETER
       WHERE ID_PRODUCT = ? AND ID_PARAM = ? FOR UPDATE`,
      [product.CONFIG_TEMPLATE_ID, parameterId],
    );
    return parameters.length !== 0;
  }

  async getProductInfo(productId: number): Promise<ProductInfo | undefined> {
    const [rows] = await this.pool.execute<(RowDataPacket & ProductInfo)[]>(
      `SELECT p.ID_PRODUCT, p.ID_CLASS, p.NAME, p.ARTICLE, p.ID_UM, u.SHORT_NAME AS UM_NAME
      FROM PRODUCT p
      INNER JOIN UNITS_OF_MEASURE u ON p.ID_UM = u.ID_UM
      WHERE p.ID_PRODUCT = ?`,
      [productId],
    );
    return rows[0];
  }

  getProductParameters(productId: number) {
    return this.readProcedure('CALL GET_PRODUCT_PARAMS(?)', [productId]);
  }

  getProductParents(productId: number) {
    return this.readProcedure('CALL GET_PRODUCT_PARENTS(?)', [productId]);
  }

  getProductsByClass(classId: number) {
    return this.readProcedure('CALL GET_PRODUCTS_BY_CLASS(?)', [classId]);
  }

  addProduct(
    classId: number,
    unitId: number | null,
    name: string,
    article: string,
  ) {
    return this.writeProcedure('CALL ADD_PRODUCT(?, ?, ?, ?)', [
      classId,
      unitId,
      name,
      article,
    ]);
  }

  moveProduct(productId: number, newClassId: number) {
    return this.writeProcedure('CALL MOVE_PRODUCT(?, ?)', [
      productId,
      newClassId,
    ]);
  }

  deleteProduct(productId: number) {
    return this.writeProcedure('CALL DEL_PRODUCT(?)', [productId]);
  }

  initProductParameters(productId: number) {
    return this.writeProcedure('CALL INIT_PRODUCT_PARAMS(?)', [productId]);
  }

  setProductParameter(input: ProductParameterInput) {
    const {
      productId,
      parameterId,
      integerValue,
      decimalValue,
      textValue,
      enumPositionId,
    } = input;
    return this.writeProcedure(
      'CALL SET_PRODUCT_PARAM(?, ?, ?, ?, ?, ?)',
      [
        productId,
        parameterId,
        integerValue,
        decimalValue,
        textValue,
        enumPositionId,
      ],
      { productId, parameterId },
    );
  }
}
