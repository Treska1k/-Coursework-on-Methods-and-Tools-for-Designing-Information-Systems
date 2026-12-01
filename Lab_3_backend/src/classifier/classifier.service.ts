import { Injectable, NotFoundException } from '@nestjs/common';
import { getSqlBusinessError } from '../database/mysql-error.js';
import { ClassifierRepository } from './classifier.repository.js';
import type { ClassInput } from './classifier.repository.js';

@Injectable()
export class ClassifierService {
  constructor(private readonly repository: ClassifierRepository) {}

  async getTree() {
    const rootId = await this.repository.findRootId();
    return rootId === undefined ? [] : this.repository.getTree(rootId);
  }

  async getClassInfo(classId: number) {
    if (classId === 0) {
      return { NAME: 'Корень классификатора', SHORT_NAME: 'ROOT' };
    }

    const info = await this.repository.findClass(classId);
    if (!info) {
      throw new NotFoundException('Класс не найден');
    }
    return info;
  }

  getChildren(classId: number) {
    return this.repository.getChildren(classId === 0 ? null : classId);
  }

  getParents(classId: number) {
    return this.repository.getParents(classId);
  }

  getTerminalClasses(classId: number) {
    return this.repository.getTerminalClasses(classId);
  }

  async getClassProducts(classId: number) {
    if (classId === 0) {
      return { data: [] };
    }
    try {
      return { data: await this.repository.getClassProducts(classId) };
    } catch (error) {
      const info = getSqlBusinessError(error);
      if (info === undefined) {
        throw error;
      }
      return { data: [], info };
    }
  }

  addClass(parentId: number | null, input: ClassInput) {
    return this.repository.addClass(parentId, input);
  }

  moveClass(classId: number, parentId: number | null) {
    return this.repository.moveClass(classId, parentId);
  }

  swapClasses(firstId: number, secondId: number) {
    return this.repository.swapClasses(firstId, secondId);
  }

  splitClass(classId: number, first: ClassInput, second: ClassInput) {
    return this.repository.splitClass(classId, first, second);
  }

  deleteClass(classId: number, cascade: boolean) {
    return this.repository.deleteClass(classId, cascade);
  }
}
