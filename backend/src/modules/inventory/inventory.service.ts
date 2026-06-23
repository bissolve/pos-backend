import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, DataSource, ILike, IsNull } from 'typeorm';
import { InventoryItem } from '../../database/entities/inventory-item.entity';
import {
  InventoryTransaction,
  InventoryTransactionType,
} from '../../database/entities/inventory-transaction.entity';
import { OrdersGateway } from '../orders/orders.gateway';
import { CreateInventoryItemDto } from './dto/create-inventory-item.dto';
import { AdjustStockDto } from './dto/adjust-stock.dto';

@Injectable()
export class InventoryService {
  constructor(
    @InjectRepository(InventoryItem)
    private readonly itemRepo: Repository<InventoryItem>,

    @InjectRepository(InventoryTransaction)
    private readonly txRepo: Repository<InventoryTransaction>,

    private readonly dataSource: DataSource,

    private readonly ordersGateway: OrdersGateway,
  ) {}

  async findAll(branchId: string, search?: string): Promise<InventoryItem[]> {
    if (search) {
      return this.itemRepo.find({
        where: { branchId, deletedAt: IsNull(), name: ILike(`%${search}%`) },
        order: { name: 'ASC' },
      });
    }
    return this.itemRepo.find({
      where: { branchId, deletedAt: IsNull() },
      order: { name: 'ASC' },
    });
  }

  async findLowStock(branchId: string): Promise<InventoryItem[]> {
    return this.itemRepo
      .createQueryBuilder('item')
      .where('item.branchId = :branchId', { branchId })
      .andWhere('item.deletedAt IS NULL')
      .andWhere('CAST(item.currentStock AS DECIMAL) <= CAST(item.lowStockThreshold AS DECIMAL)')
      .orderBy('item.name', 'ASC')
      .getMany();
  }

  async create(
    franchiseId: string,
    branchId: string,
    dto: CreateInventoryItemDto,
  ): Promise<InventoryItem> {
    const item = this.itemRepo.create({
      franchiseId,
      branchId,
      name: dto.name,
      unit: dto.unit ?? 'pcs',
      lowStockThreshold: dto.lowStockThreshold ?? 5,
      unitCost: dto.unitCost ?? 0,
      category: dto.category ?? 'General',
      currentStock: 0,
    });
    return this.itemRepo.save(item);
  }

  async update(
    id: string,
    branchId: string,
    dto: Partial<CreateInventoryItemDto>,
  ): Promise<InventoryItem> {
    const item = await this.itemRepo.findOne({
      where: { id, branchId, deletedAt: IsNull() },
    });
    if (!item) throw new NotFoundException(`Inventory item ${id} not found`);
    Object.assign(item, dto);
    return this.itemRepo.save(item);
  }

  async adjustStock(
    id: string,
    branchId: string,
    franchiseId: string,
    userId: string,
    dto: AdjustStockDto,
  ): Promise<InventoryItem> {
    return this.dataSource.transaction(async (manager) => {
      const itemRepo = manager.getRepository(InventoryItem);
      const txRepo = manager.getRepository(InventoryTransaction);

      const item = await itemRepo.findOne({
        where: { id, branchId, deletedAt: IsNull() },
        lock: { mode: 'pessimistic_write' },
      });
      if (!item) throw new NotFoundException(`Inventory item ${id} not found`);

      const currentStock = Number(item.currentStock);
      let newStock: number;

      switch (dto.type) {
        case InventoryTransactionType.IN:
          newStock = currentStock + dto.quantity;
          break;
        case InventoryTransactionType.OUT:
        case InventoryTransactionType.WASTE:
          newStock = Math.max(0, currentStock - dto.quantity);
          break;
        case InventoryTransactionType.ADJUSTMENT:
          newStock = dto.quantity;
          break;
        default:
          newStock = currentStock;
      }

      item.currentStock = newStock;
      const savedItem = await itemRepo.save(item);

      await txRepo.save(
        txRepo.create({
          itemId: id,
          franchiseId,
          branchId,
          type: dto.type,
          quantity: dto.quantity,
          notes: dto.notes ?? null,
          createdByUserId: userId,
        }),
      );

      if (newStock <= Number(item.lowStockThreshold)) {
        this.ordersGateway.emitInventoryAlert(branchId, id, item.name, newStock);
      }

      return savedItem;
    });
  }

  async delete(id: string, branchId: string): Promise<void> {
    const item = await this.itemRepo.findOne({
      where: { id, branchId, deletedAt: IsNull() },
    });
    if (!item) throw new NotFoundException(`Inventory item ${id} not found`);
    await this.itemRepo.softDelete(id);
  }

  async getTransactionHistory(
    itemId: string,
    branchId: string,
    limit = 50,
  ): Promise<InventoryTransaction[]> {
    return this.txRepo.find({
      where: { itemId, branchId },
      order: { createdAt: 'DESC' },
      take: limit,
    });
  }
}
