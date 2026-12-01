import { Controller, Get, UseFilters } from '@nestjs/common';
import { ApiErrorsFilter } from '../common/api-errors.filter.js';
import { ClassifierService } from './classifier.service.js';

@Controller('tree')
@UseFilters(new ApiErrorsFilter(true))
export class TreeController {
  constructor(private readonly classifier: ClassifierService) {}

  @Get()
  getTree() {
    return this.classifier.getTree();
  }
}
