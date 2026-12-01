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
  optionalInteger,
  readInteger,
  readPathId,
  requireBody,
} from '../common/request-validation.js';
import { ProductsService } from './products.servise.js';

function optionalDecimal(value: unknown, field: string): number | null {
  if (value == null || value === '') {
    return null;
  }
  const number =
    typeof value === 'string' &&
    /^[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:e[+-]?\d+)?$/i.test(value)
      ? Number(value)
      : value;
  if (typeof number !== 'number' || !Number.isFinite(number)) {
    throw new BadRequestException(
      `Поле ${field} должно содержать вещественное число`,
    );
  }
  return number;
}

function readText(
  value: unknown,
  field: string,
  maxLength: number,
  required = true,
): string {
  if (
    typeof value !== 'string' ||
    (required && !value.trim()) ||
    Array.from(value).length > maxLength
  ) {
    throw new BadRequestException(
      `Поле ${field} должно содержать текст длиной от ${required ? 1 : 0} до ${maxLength} символов`,
    );
  }
  return value;
}

@Controller('products')
@UseFilters(new ApiErrorsFilter())
export class ProductsController {
  constructor(private readonly products: ProductsService) {}

  @Get('info/:productId')
  async getProductInfo(@Param('productId') value: string) {
    const productId = readPathId(value, 'Изделие не найдено');
    return {
      success: true,
      data: await this.products.getProductInfo(productId),
    };
  }

  @Get('parents/:productId')
  async getProductParents(@Param('productId') value: string) {
    const productId = readPathId(value, 'Изделие не найдено');
    return {
      success: true,
      data: await this.products.getProductParents(productId),
    };
  }

  @Get('parameters/:productId')
  async getProductParameters(@Param('productId') value: string) {
    const productId = readPathId(value, 'Изделие не найдено');
    return {
      success: true,
      data: await this.products.getProductParameters(productId),
    };
  }

  @Get('by_class/:classId')
  async getProductsByClass(@Param('classId') value: string) {
    const classId = readPathId(value, 'Класс не найден');
    return {
      success: true,
      data: await this.products.getProductsByClass(classId),
    };
  }

  @Post()
  @HttpCode(HttpStatus.OK)
  async addProduct(@Body() value: unknown) {
    const body = requireBody(value);
    const classId = readInteger(body.id_class, 'id_class', 0);
    const unitId = optionalInteger(body.id_um, 'id_um', 0);
    const name = readText(body.name, 'name', 150);
    const article = readText(body.article, 'article', 50);
    return successMessage(
      await this.products.addProduct(classId, unitId, name, article),
    );
  }

  @Put('move')
  async moveProduct(@Body() value: unknown) {
    const body = requireBody(value);
    const productId = readInteger(body.id_product, 'id_product', 0);
    const newClassId = readInteger(body.new_class_id, 'new_class_id', 0);
    return successMessage(
      await this.products.moveProduct(productId, newClassId),
    );
  }

  @Delete(':productId')
  async deleteProduct(@Param('productId') value: string) {
    const productId = readPathId(value, 'Изделие не найдено');
    return successMessage(await this.products.deleteProduct(productId));
  }

  @Post('init_params')
  @HttpCode(HttpStatus.OK)
  async initProductParameters(@Body() value: unknown) {
    const body = requireBody(value);
    const productId = readInteger(body.id_product, 'id_product', 0);
    return successMessage(await this.products.initProductParameters(productId));
  }

  @Put('set_param')
  async setProductParameter(@Body() value: unknown) {
    const body = requireBody(value);
    return successMessage(
      await this.products.setProductParameter({
        productId: readInteger(body.id_product, 'id_product', 0),
        parameterId: readInteger(body.id_param, 'id_param', 0),
        integerValue: optionalInteger(body.val_int, 'val_int', MIN_INT32),
        decimalValue: optionalDecimal(body.val_double, 'val_double'),
        textValue:
          body.val_str == null
            ? null
            : readText(body.val_str, 'val_str', 150, false),
        enumPositionId: optionalInteger(body.id_enum_pos, 'id_enum_pos', 0),
      }),
    );
  }
}
