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
  optionalDecimal,
  optionalId,
  readPathId,
  requireBody,
  requireId,
  requireText,
} from '../common/request-validation.js';
import { ParametersService } from './parameters.service.js';

@Controller('parameters')
@UseFilters(new ApiErrorsFilter())
export class ParametersController {
  constructor(private readonly parameters: ParametersService) {}

  @Get('global')
  async getGlobalParameters() {
    return { success: true, data: await this.parameters.getGlobalParameters() };
  }

  @Get('classes')
  async getClassesWithParameters() {
    return {
      success: true,
      data: await this.parameters.getClassesWithParameters(),
    };
  }

  @Get('class/:classId')
  async getClassParameters(@Param('classId') value: string) {
    const classId = readPathId(value, 'Класс не найден');
    return {
      success: true,
      data: await this.parameters.getClassParameters(classId),
    };
  }

  @Get('aggregate/:aggregateId')
  async getAggregateComponents(@Param('aggregateId') value: string) {
    const aggregateId = readPathId(value, 'Параметр-агрегат не найден');
    return {
      success: true,
      data: await this.parameters.getAggregateComponents(aggregateId),
    };
  }

  @Post('global')
  @HttpCode(HttpStatus.OK)
  async addParameter(@Body() value: unknown) {
    const body = requireBody(value);
    return successMessage(
      await this.parameters.addParameter({
        shortName: requireText(body.short_name, 'short_name', 20),
        name: requireText(body.name, 'name', 150),
        unitId: optionalId(body.id_um, 'id_um'),
        typeId: requireId(body.id_type, 'id_type'),
      }),
    );
  }

  @Post('bind')
  @HttpCode(HttpStatus.OK)
  async bindParameter(@Body() value: unknown) {
    const body = requireBody(value);
    return successMessage(
      await this.parameters.bindParameter(
        requireId(body.id_class, 'id_class'),
        requireId(body.id_param, 'id_param'),
        optionalDecimal(body.min_val, 'min_val'),
        optionalDecimal(body.max_val, 'max_val'),
      ),
    );
  }

  @Post('inherit')
  @HttpCode(HttpStatus.OK)
  async inheritParameters(@Body() value: unknown) {
    const body = requireBody(value);
    return successMessage(
      await this.parameters.inheritParameters(
        requireId(body.parent_class_id, 'parent_class_id'),
        requireId(body.child_class_id, 'child_class_id'),
      ),
    );
  }

  @Put('swap')
  async swapParameters(@Body() value: unknown) {
    const body = requireBody(value);
    return successMessage(
      await this.parameters.swapParameters(
        requireId(body.id_class, 'id_class'),
        requireId(body.id_param_1, 'id_param_1'),
        requireId(body.id_param_2, 'id_param_2'),
      ),
    );
  }

  @Delete('delete')
  async deleteParameter(@Body() value: unknown) {
    const body = requireBody(value);
    const action = body.action_type;
    switch (action) {
      case 'global_delete':
        return successMessage(
          await this.parameters.deleteParameter(
            requireId(body.id_param, 'id_param'),
          ),
        );
      case 'safe_unbind':
      case 'cascade_unbind':
        return successMessage(
          await this.parameters.unbindParameter(
            requireId(body.id_class, 'id_class'),
            requireId(body.id_param, 'id_param'),
            action === 'cascade_unbind',
          ),
        );
      default:
        throw new BadRequestException('Неизвестный тип операции удаления');
    }
  }

  @Post('aggregate')
  @HttpCode(HttpStatus.OK)
  async addAggregateComponent(@Body() value: unknown) {
    const body = requireBody(value);
    return successMessage(
      await this.parameters.addAggregateComponent(
        requireId(body.id_aggregate, 'id_aggregate'),
        requireId(body.id_child, 'id_child'),
      ),
    );
  }
}
