import { Catch, HttpException, HttpStatus, Logger } from '@nestjs/common';
import type { ArgumentsHost, ExceptionFilter } from '@nestjs/common';
import type { Response } from 'express';
import { getSqlBusinessError } from '../database/mysql-error.js';

@Catch()
export class ApiErrorsFilter implements ExceptionFilter {
  private readonly logger = new Logger(ApiErrorsFilter.name);

  constructor(private readonly treeResponse = false) {}

  catch(error: unknown, host: ArgumentsHost): void {
    const response = host.switchToHttp().getResponse<Response>();
    const { status, message } = this.describe(error);
    const body = this.treeResponse
      ? { error: message }
      : { success: false, error: message };

    response.status(status).json(body);
  }

  private describe(error: unknown): { status: number; message: string } {
    if (error instanceof HttpException) {
      return { status: error.getStatus(), message: error.message };
    }

    if (!this.treeResponse) {
      const businessError = getSqlBusinessError(error);
      if (businessError !== undefined) {
        return { status: HttpStatus.BAD_REQUEST, message: businessError };
      }

      if (typeof error === 'object' && error !== null && 'code' in error) {
        if (error.code === 'ER_ROW_IS_REFERENCED_2') {
          return {
            status: HttpStatus.BAD_REQUEST,
            message:
              'Операцию нельзя выполнить: на запись ссылаются другие данные.',
          };
        }
        if (error.code === 'ER_NO_REFERENCED_ROW_2') {
          return {
            status: HttpStatus.BAD_REQUEST,
            message: 'Связанная запись не найдена.',
          };
        }
        if (error.code === 'ER_DUP_ENTRY') {
          return {
            status: HttpStatus.BAD_REQUEST,
            message: 'Запись с таким ключом уже существует.',
          };
        }
      }
    }

    this.logger.error(
      'Ошибка API',
      error instanceof Error ? error.stack : error,
    );
    return {
      status: HttpStatus.INTERNAL_SERVER_ERROR,
      message: this.treeResponse
        ? 'Не удалось выполнить запрос к классификатору.'
        : 'Не удалось выполнить запрос.',
    };
  }
}
