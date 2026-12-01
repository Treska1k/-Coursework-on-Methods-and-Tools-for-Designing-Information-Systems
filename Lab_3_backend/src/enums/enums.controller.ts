import {
  BadRequestException,
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Post,
  Put,
  UseFilters,
} from '@nestjs/common';
import { ApiErrorsFilter } from '../common/api-errors.filter.js';
import { successMessage } from '../common/api-response.js';
import {
  MIN_INT32,
  optionalDecimal,
  optionalInteger,
  readPathId,
  requireBody,
  requireId,
} from '../common/request-validation.js';
import type { EnumValueInput } from './enums.repository.js';
import { EnumsService } from './enums.service.js';

function optionalText(
  value: unknown,
  field: string,
  maxLength: number,
): string | null {
  if (value == null) {
    return null;
  }
  if (typeof value !== 'string' || Array.from(value).length > maxLength) {
    throw new BadRequestException(
      `Поле ${field} должно содержать не более ${maxLength} символов`,
    );
  }
  return value;
}

function readEnumValue(body: Record<string, unknown>): EnumValueInput {
  return {
    name: optionalText(body.name, 'name', 150),
    doubleValue: optionalDecimal(body.double_val, 'double_val'),
    intValue: optionalInteger(body.int_val, 'int_val', MIN_INT32),
    picture: optionalText(body.pic_val, 'pic_val', 255),
  };
}

@Controller('enums')
@UseFilters(new ApiErrorsFilter())
export class EnumsController {
  constructor(private readonly enums: EnumsService) {}

  @Get('list/:enumId')
  async getEnumValues(@Param('enumId') value: string) {
    const enumId = readPathId(value, 'Перечисление не найдено');
    return { success: true, data: await this.enums.getEnumValues(enumId) };
  }

  @Get('dictionaries')
  async getDictionaries() {
    return { success: true, data: await this.enums.getDictionaries() };
  }

  @Post('val')
  @HttpCode(HttpStatus.OK)
  async addEnumValue(@Body() value: unknown) {
    const body = requireBody(value);
    return successMessage(
      await this.enums.addEnumValue(
        requireId(body.id_enum, 'id_enum'),
        optionalText(body.short_name, 'short_name', 20),
        readEnumValue(body),
      ),
    );
  }

  @Put('val')
  async editEnumValue(@Body() value: unknown) {
    const body = requireBody(value);
    return successMessage(
      await this.enums.editEnumValue(
        requireId(body.id_pos, 'id_pos'),
        readEnumValue(body),
      ),
    );
  }

  @Put('swap')
  async swapEnumValues(@Body() value: unknown) {
    const body = requireBody(value);
    return successMessage(
      await this.enums.swapEnumValues(
        requireId(body.id_pos_1, 'id_pos_1'),
        requireId(body.id_pos_2, 'id_pos_2'),
      ),
    );
  }

  @Delete('val/:positionId')
  async deleteEnumValue(@Param('positionId') value: string) {
    const positionId = readPathId(value, 'Значение перечисления не найдено');
    return successMessage(await this.enums.deleteEnumValue(positionId));
  }

  @Delete('clear/:enumId')
  async clearEnumValues(@Param('enumId') value: string) {
    const enumId = readPathId(value, 'Перечисление не найдено');
    return successMessage(await this.enums.clearEnumValues(enumId));
  }
}
