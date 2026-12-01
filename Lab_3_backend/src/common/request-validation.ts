import { BadRequestException, NotFoundException } from '@nestjs/common';

const MAX_INT32 = 2_147_483_647;
export const MIN_INT32 = -2_147_483_648;

function parseInteger(value: unknown, min: number): number | undefined {
  const number =
    typeof value === 'string' && /^-?\d+$/.test(value) ? Number(value) : value;
  if (
    typeof number === 'number' &&
    Number.isInteger(number) &&
    number >= min &&
    number <= MAX_INT32
  ) {
    return number;
  }
}

function parseId(value: unknown): number | undefined {
  if (typeof value === 'string' && value.startsWith('-')) {
    return undefined;
  }
  return parseInteger(value, 0);
}

export function readPathId(value: string, notFoundMessage: string): number {
  const id = parseId(value);
  if (id === undefined) {
    throw new NotFoundException(notFoundMessage);
  }
  return id;
}

export function requireId(value: unknown, field: string): number {
  const id = parseId(value);
  if (id === undefined) {
    throw new BadRequestException(`Поле ${field} должно содержать целый ID`);
  }
  return id;
}

export function optionalId(value: unknown, field: string): number | null {
  return value == null || value === '' ? null : requireId(value, field);
}

export function readInteger(
  value: unknown,
  field: string,
  min: number,
): number {
  const number = parseInteger(value, min);
  if (number === undefined) {
    throw new BadRequestException(
      `Поле ${field} должно содержать целое число от ${min} до ${MAX_INT32}`,
    );
  }
  return number;
}

export function optionalInteger(
  value: unknown,
  field: string,
  min: number,
): number | null {
  return value == null || value === '' ? null : readInteger(value, field, min);
}

export function requireBody(value: unknown): Record<string, unknown> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) {
    throw new BadRequestException('Ожидался объект JSON');
  }
  return value as Record<string, unknown>;
}

export function requireText(
  value: unknown,
  field: string,
  maxLength: number,
): string {
  if (
    typeof value !== 'string' ||
    !value.trim() ||
    Array.from(value).length > maxLength
  ) {
    throw new BadRequestException(
      `Поле ${field} должно содержать от 1 до ${maxLength} символов`,
    );
  }
  return value;
}

export function optionalText(value: unknown, field: string, limit: number) {
  if (value == null) return null;
  if (typeof value !== 'string' || Array.from(value).length > limit) {
    throw new BadRequestException(
      `Поле ${field} должно содержать до ${limit} символов.`,
    );
  }
  return value;
}

export function optionalDecimal(value: unknown, field: string): number | null {
  if (value == null || value === '') {
    return null;
  }
  const number =
    typeof value === 'string' &&
    /^[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:e[+-]?\d+)?$/i.test(value)
      ? Number(value)
      : value;
  if (typeof number !== 'number' || !Number.isFinite(number)) {
    throw new BadRequestException(`Поле ${field} должно содержать число`);
  }
  return number;
}

export function readDate(value: unknown): string {
  if (typeof value === 'string' && /^[1-9]\d{3}-\d{2}-\d{2}$/.test(value)) {
    const date = new Date(value + 'T00:00:00Z');
    if (!Number.isNaN(date.getTime()) && date.toISOString().startsWith(value)) {
      return value;
    }
  }
  throw new BadRequestException(
    'Укажите существующую дату в формате ГГГГ-ММ-ДД.',
  );
}
