import { ConflictException } from '@nestjs/common';
import type {
  Pool,
  PoolConnection,
  ProcedureCallPacket,
  QueryOptions,
  RowDataPacket,
} from 'mysql2/promise';

type SqlValue = number | string | null;

export async function readProcedure(
  pool: Pool,
  sql: string | QueryOptions,
  values: SqlValue[] = [],
) {
  return (await readProcedureSets(pool, sql, values)).flat();
}

export async function readProcedureSets(
  executor: Pool | PoolConnection,
  sql: string | QueryOptions,
  values: SqlValue[] = [],
) {
  const options = typeof sql === 'string' ? { sql } : sql;
  const [result] = await executor.execute<ProcedureCallPacket>(options, values);
  return Array.isArray(result) ? result.filter(Array.isArray) : [];
}

export function procedureMessage(
  sets: Awaited<ReturnType<typeof readProcedureSets>>,
) {
  const message: unknown = sets.findLast(
    (set) => typeof set[0]?.Result === 'string',
  )?.[0]?.Result;
  return typeof message === 'string' ? message : undefined;
}

export async function callMutation(
  executor: Pool | PoolConnection,
  sql: string,
  values: SqlValue[],
  returnsId = false,
) {
  const message = procedureMessage(
    await readProcedureSets(executor, sql, values),
  );
  if (!returnsId) return { message };
  // LAST_INSERT_ID() принадлежит сессии, выполнившей вставку.
  if (!('release' in executor))
    throw new Error('Для чтения ID требуется соединение.');
  const [[row]] = await executor.execute<(RowDataPacket & { id: number })[]>(
    'SELECT LAST_INSERT_ID() AS id',
  );
  return { message, id: row.id };
}

// Для процедур, которые выполняются в транзакции вызывающего кода.
export async function writeProcedure(
  pool: Pool,
  sql: string,
  values: SqlValue[],
): Promise<string | undefined> {
  const connection = await pool.getConnection();
  try {
    return await runInTransaction(connection, async () =>
      procedureMessage(await readProcedureSets(connection, sql, values)),
    );
  } finally {
    connection.release();
  }
}

export async function runInTransaction<T>(
  connection: PoolConnection,
  operation: () => Promise<T>,
): Promise<T> {
  try {
    await connection.beginTransaction();
    const result = await operation();
    await connection.commit();
    return result;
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
  }
}

export async function writeProductStructure<T>(
  pool: Pool,
  operation: (connection: PoolConnection) => Promise<T>,
  procedureOwnsTransaction = false,
): Promise<T> {
  const connection = await pool.getConnection();
  let reusable = false;
  try {
    // Версионирование копирует одновременно спецификации и маршруты.
    const [rows] = await connection.execute<
      (RowDataPacket & { acquired: number | null })[]
    >("SELECT GET_LOCK(CONCAT(DATABASE(), ':bom-write'), 5) AS acquired");
    if (rows[0]?.acquired !== 1) {
      throw new ConflictException(
        'Другая операция с составом или маршрутом ещё выполняется. Повторите запрос.',
      );
    }
    const result = procedureOwnsTransaction
      ? await operation(connection)
      : await runInTransaction(connection, () => operation(connection));
    reusable = true;
    return result;
  } finally {
    if (reusable) {
      try {
        await connection.execute(
          "SELECT RELEASE_LOCK(CONCAT(DATABASE(), ':bom-write'))",
        );
        connection.release();
      } catch {
        connection.destroy();
      }
    } else {
      connection.destroy();
    }
  }
}
