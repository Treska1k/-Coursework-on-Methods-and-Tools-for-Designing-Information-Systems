import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Post,
  UseFilters,
} from '@nestjs/common';
import { ApiErrorsFilter } from '../common/api-errors.filter.js';
import { successMessage } from '../common/api-response.js';
import {
  optionalDecimal,
  optionalId,
  readPathId,
  requireBody,
  requireText,
} from '../common/request-validation.js';
import { UnitsService } from './units.service.js';

@Controller('units')
@UseFilters(new ApiErrorsFilter())
export class UnitsController {
  constructor(private readonly units: UnitsService) {}

  @Get()
  async getUnits() {
    return { success: true, data: await this.units.getUnits() };
  }

  @Get('conversion/:unitId')
  async getConversion(@Param('unitId') value: string) {
    const unitId = readPathId(value, 'ЕИ не найдена');
    return { success: true, data: await this.units.getConversion(unitId) };
  }

  @Post()
  @HttpCode(HttpStatus.OK)
  async addUnit(@Body() value: unknown) {
    const body = requireBody(value);
    const multiplier = optionalDecimal(body.multiplier, 'multiplier');
    return successMessage(
      await this.units.addUnit({
        code: requireText(body.code, 'code', 15),
        shortName: requireText(body.short_name, 'short_name', 20),
        name: requireText(body.name, 'name', 50),
        baseUnitId: optionalId(body.base_um_id, 'base_um_id'),
        // MySQL получает исходную строку для точного преобразования в DECIMAL.
        multiplier: multiplier === null ? null : String(body.multiplier),
      }),
    );
  }

  @Delete(':unitId')
  async deleteUnit(@Param('unitId') value: string) {
    const unitId = readPathId(value, 'ЕИ не найдена');
    return successMessage(await this.units.deleteUnit(unitId));
  }
}
