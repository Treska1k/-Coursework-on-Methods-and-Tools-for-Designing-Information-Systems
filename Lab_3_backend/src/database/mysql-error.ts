export function getSqlBusinessError(error: unknown): string | undefined {
  if (
    typeof error === 'object' &&
    error !== null &&
    'sqlState' in error &&
    error.sqlState === '45000' &&
    'sqlMessage' in error &&
    typeof error.sqlMessage === 'string'
  ) {
    return error.sqlMessage;
  }
}
