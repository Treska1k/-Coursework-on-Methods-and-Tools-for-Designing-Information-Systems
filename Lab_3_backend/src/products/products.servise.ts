import { Injectable, NotFoundException } from '@nestjs/common';
import { ProductsRepository } from './products.repository.js';
import type { ProductParameterInput } from './products.repository.js';

@Injectable()
export class ProductsService {
  constructor(private readonly repository: ProductsRepository) {}

  async getProductInfo(productId: number) {
    const productInfo = await this.repository.getProductInfo(productId);
    if (!productInfo) {
      throw new NotFoundException('Изделие не найдено');
    }
    return productInfo;
  }

  getProductParameters(productId: number) {
    return this.repository.getProductParameters(productId);
  }

  getProductParents(productId: number) {
    return this.repository.getProductParents(productId);
  }

  getProductsByClass(classId: number) {
    return this.repository.getProductsByClass(classId);
  }

  addProduct(
    classId: number,
    unitId: number | null,
    name: string,
    article: string,
  ) {
    return this.repository.addProduct(classId, unitId, name, article);
  }

  moveProduct(productId: number, newClassId: number) {
    return this.repository.moveProduct(productId, newClassId);
  }

  deleteProduct(productId: number) {
    return this.repository.deleteProduct(productId);
  }

  initProductParameters(productId: number) {
    return this.repository.initProductParameters(productId);
  }

  setProductParameter(input: ProductParameterInput) {
    return this.repository.setProductParameter(input);
  }
}
