import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Post,
  Put,
  Query,
  UseFilters,
} from '@nestjs/common';
import { ApiErrorsFilter } from '../common/api-errors.filter.js';
import { successMessage } from '../common/api-response.js';
import {
  optionalId,
  readPathId,
  requireBody,
  requireId,
  requireText,
} from '../common/request-validation.js';
import { EnumsService } from '../enums/enums.service.js';
import { ParametersService } from '../parameters/parameters.service.js';
import type { ClassInput } from './classifier.repository.js';
import { ClassifierService } from './classifier.service.js';

function pathId(value: string): number {
  return readPathId(value, 'Класс не найден');
}

function readClassInput(
  body: Record<string, unknown>,
  suffix = '',
): ClassInput {
  const unit = `id_um${suffix}`;
  const shortName = `short_name${suffix}`;
  const name = `name${suffix}`;
  return {
    unitId: optionalId(body[unit], unit),
    shortName: requireText(body[shortName], shortName, 20),
    name: requireText(body[name], name, 100),
  };
}

@Controller('classes')
@UseFilters(new ApiErrorsFilter())
export class ClassesController {
  constructor(
    private readonly classifier: ClassifierService,
    private readonly parameters: ParametersService,
    private readonly enums: EnumsService,
  ) {}

  @Get('parents/:classId')
  async getParents(@Param('classId') id: string) {
    return {
      success: true,
      data: await this.classifier.getParents(pathId(id)),
    };
  }

  @Get('terminal/:classId')
  async getTerminalClasses(@Param('classId') id: string) {
    return {
      success: true,
      data: await this.classifier.getTerminalClasses(pathId(id)),
    };
  }

  @Get('info/:classId')
  async getClassInfo(@Param('classId') id: string) {
    return {
      success: true,
      data: await this.classifier.getClassInfo(pathId(id)),
    };
  }

  @Get('children/:classId')
  async getChildren(@Param('classId') id: string) {
    return {
      success: true,
      data: await this.classifier.getChildren(pathId(id)),
    };
  }

  @Get('products/:classId')
  async getClassProducts(@Param('classId') id: string) {
    return {
      success: true,
      ...(await this.classifier.getClassProducts(pathId(id))),
    };
  }

  @Get('enums/:classId')
  async getClassEnums(@Param('classId') id: string) {
    return {
      success: true,
      data: await this.enums.getEnumValues(pathId(id)),
    };
  }

  @Get('parameters/:classId')
  async getClassParameters(@Param('classId') id: string) {
    const classId = pathId(id);
    return {
      success: true,
      data:
        classId === 0 ? [] : await this.parameters.getClassParameters(classId),
    };
  }

  @Post()
  @HttpCode(HttpStatus.OK)
  async addClass(@Body() value: unknown) {
    const body = requireBody(value);
    const parentId = optionalId(body.main_classifier, 'main_classifier');
    return successMessage(
      await this.classifier.addClass(parentId || null, readClassInput(body)),
    );
  }

  @Put('move')
  async moveClass(@Body() value: unknown) {
    const body = requireBody(value);
    const classId = requireId(body.id_classifier, 'id_classifier');
    const parentId = optionalId(body.new_parent_id, 'new_parent_id');
    return successMessage(
      await this.classifier.moveClass(classId, parentId || null),
    );
  }

  @Put('swap')
  async swapClasses(@Body() value: unknown) {
    const body = requireBody(value);
    const first = requireId(body.id_1, 'id_1');
    const second = requireId(body.id_2, 'id_2');
    return successMessage(await this.classifier.swapClasses(first, second));
  }

  @Post('split')
  @HttpCode(HttpStatus.OK)
  async splitClass(@Body() value: unknown) {
    const body = requireBody(value);
    const classId = requireId(body.id_class, 'id_class');
    return successMessage(
      await this.classifier.splitClass(
        classId,
        readClassInput(body, '_1'),
        readClassInput(body, '_2'),
      ),
    );
  }

  @Delete(':classId')
  async deleteClass(
    @Param('classId') id: string,
    @Query('cascade') value: unknown,
  ) {
    const first = Array.isArray(value) ? value[0] : value;
    const cascade = typeof first === 'string' && first.toLowerCase() === 'true';
    return successMessage(
      await this.classifier.deleteClass(pathId(id), cascade),
    );
  }
}
