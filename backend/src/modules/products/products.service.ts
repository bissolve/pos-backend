import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, IsNull } from 'typeorm';
import { Category } from '../../database/entities/category.entity';
import { Product } from '../../database/entities/product.entity';
import { ModifierGroup } from '../../database/entities/modifier-group.entity';
import { ModifierOption } from '../../database/entities/modifier-option.entity';
import { CreateCategoryDto } from './dto/create-category.dto';
import { CreateProductDto } from './dto/create-product.dto';

@Injectable()
export class ProductsService {
  constructor(
    @InjectRepository(Category)
    private readonly categoryRepo: Repository<Category>,

    @InjectRepository(Product)
    private readonly productRepo: Repository<Product>,

    @InjectRepository(ModifierGroup)
    private readonly modifierGroupRepo: Repository<ModifierGroup>,

    @InjectRepository(ModifierOption)
    private readonly modifierOptionRepo: Repository<ModifierOption>,
  ) {}

  // ─── Categories ─────────────────────────────────────────────────────────────

  async getCategories(branchId: string, franchiseId: string): Promise<Category[]> {
    return this.categoryRepo.find({
      where: [
        { branchId, isActive: true, deletedAt: IsNull() },
        { franchiseId, branchId: IsNull(), isActive: true, deletedAt: IsNull() },
      ],
      order: { sortOrder: 'ASC', name: 'ASC' },
    });
  }

  async createCategory(
    franchiseId: string,
    branchId: string,
    dto: CreateCategoryDto,
  ): Promise<Category> {
    const category = this.categoryRepo.create({
      franchiseId,
      branchId,
      name: dto.name,
      nameAr: dto.nameAr ?? null,
      emoji: dto.emoji ?? '🍽️',
      sortOrder: dto.sortOrder ?? 0,
    });
    return this.categoryRepo.save(category);
  }

  async updateCategory(
    id: string,
    branchId: string,
    dto: Partial<CreateCategoryDto>,
  ): Promise<Category> {
    const category = await this.categoryRepo.findOne({
      where: { id, branchId, deletedAt: IsNull() },
    });
    if (!category) throw new NotFoundException(`Category ${id} not found`);
    Object.assign(category, dto);
    return this.categoryRepo.save(category);
  }

  async deleteCategory(id: string, branchId: string): Promise<void> {
    const category = await this.categoryRepo.findOne({
      where: { id, branchId, deletedAt: IsNull() },
    });
    if (!category) throw new NotFoundException(`Category ${id} not found`);
    await this.categoryRepo.softDelete(id);
  }

  // ─── Products ────────────────────────────────────────────────────────────────

  async getProducts(branchId: string, categoryId?: string): Promise<Product[]> {
    const qb = this.productRepo
      .createQueryBuilder('product')
      .leftJoinAndSelect('product.category', 'category')
      .where('(product.branchId = :branchId OR product.branchId IS NULL)', { branchId })
      .andWhere('product.isAvailable = true')
      .andWhere('product.deletedAt IS NULL')
      .orderBy('product.sortOrder', 'ASC')
      .addOrderBy('product.name', 'ASC');

    if (categoryId) {
      qb.andWhere('product.categoryId = :categoryId', { categoryId });
    }

    return qb.getMany();
  }

  async getAllProducts(branchId: string): Promise<Product[]> {
    return this.productRepo.find({
      where: { branchId, deletedAt: IsNull() },
      relations: ['category'],
      order: { sortOrder: 'ASC', name: 'ASC' },
    });
  }

  async getProductById(id: string, branchId: string): Promise<Product> {
    const product = await this.productRepo.findOne({
      where: { id, deletedAt: IsNull() },
      relations: ['category', 'modifierGroups', 'modifierGroups.options'],
    });
    if (!product) throw new NotFoundException(`Product ${id} not found`);
    return product;
  }

  async createProduct(
    franchiseId: string,
    branchId: string,
    dto: CreateProductDto,
  ): Promise<Product> {
    const product = this.productRepo.create({
      franchiseId,
      branchId,
      categoryId: dto.categoryId ?? null,
      name: dto.name,
      nameAr: dto.nameAr ?? null,
      description: dto.description ?? null,
      price: dto.price,
      vatRate: dto.vatRate ?? 0.05,
      isAvailable: dto.isAvailable ?? true,
      prepTimeMinutes: dto.prepTimeMinutes ?? 0,
      sortOrder: dto.sortOrder ?? 0,
    });
    return this.productRepo.save(product);
  }

  async updateProduct(
    id: string,
    branchId: string,
    dto: Partial<CreateProductDto>,
  ): Promise<Product> {
    const product = await this.productRepo.findOne({
      where: { id, branchId, deletedAt: IsNull() },
    });
    if (!product) throw new NotFoundException(`Product ${id} not found`);
    Object.assign(product, dto);
    return this.productRepo.save(product);
  }

  async toggleAvailability(
    id: string,
    branchId: string,
    available: boolean,
  ): Promise<Product> {
    const product = await this.productRepo.findOne({
      where: { id, branchId, deletedAt: IsNull() },
    });
    if (!product) throw new NotFoundException(`Product ${id} not found`);
    product.isAvailable = available;
    return this.productRepo.save(product);
  }

  async deleteProduct(id: string, branchId: string): Promise<void> {
    const product = await this.productRepo.findOne({
      where: { id, branchId, deletedAt: IsNull() },
    });
    if (!product) throw new NotFoundException(`Product ${id} not found`);
    await this.productRepo.softDelete(id);
  }
}
