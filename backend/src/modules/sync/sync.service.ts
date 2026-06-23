import { Injectable, Logger } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, MoreThan } from 'typeorm';
import { Order } from '../../database/entities/order.entity';
import { Product } from '../../database/entities/product.entity';
import { InventoryItem } from '../../database/entities/inventory-item.entity';
import { OrdersService } from '../orders/orders.service';
import { SyncPayloadDto } from './dto/sync-payload.dto';
import { CreateOrderDto } from '../orders/dto/create-order.dto';

export interface SyncResult {
  synced: number;
  skipped: number;
  errors: Array<{ localId: string; error: string }>;
}

export interface PullResult {
  orders: Order[];
  products: Product[];
  inventoryItems: InventoryItem[];
  pulledAt: string;
}

@Injectable()
export class SyncService {
  private readonly logger = new Logger(SyncService.name);

  constructor(
    @InjectRepository(Order)
    private readonly orderRepo: Repository<Order>,

    @InjectRepository(Product)
    private readonly productRepo: Repository<Product>,

    @InjectRepository(InventoryItem)
    private readonly inventoryRepo: Repository<InventoryItem>,

    private readonly ordersService: OrdersService,
  ) {}

  async pushChanges(
    branchId: string,
    franchiseId: string,
    userId: string,
    payload: SyncPayloadDto,
  ): Promise<SyncResult> {
    let synced = 0;
    let skipped = 0;
    const errors: Array<{ localId: string; error: string }> = [];

    for (const orderDto of payload.orders) {
      try {
        // Check if already synced via externalOrderId (using localId as externalOrderId)
        const existing = await this.orderRepo.findOne({
          where: { externalOrderId: orderDto.localId, branchId },
        });

        if (existing) {
          skipped++;
          continue;
        }

        const createDto: CreateOrderDto = {
          channel: orderDto.channel,
          type: orderDto.type,
          tableId: orderDto.tableId,
          customerId: orderDto.customerId,
          customerName: orderDto.customerName,
          customerPhone: orderDto.customerPhone,
          notes: orderDto.notes,
          discountAmount: orderDto.discountAmount,
          deliveryFee: orderDto.deliveryFee,
          externalOrderId: orderDto.localId,
          items: orderDto.items,
        };

        const created = await this.ordersService.create(
          branchId,
          franchiseId,
          userId,
          createDto,
        );

        // Mark as synced
        await this.orderRepo.update(created.id, { syncedAt: new Date() });
        synced++;
      } catch (err) {
        const message = err instanceof Error ? err.message : String(err);
        this.logger.error(`Failed to sync order ${orderDto.localId}: ${message}`);
        errors.push({ localId: orderDto.localId, error: message });
      }
    }

    return { synced, skipped, errors };
  }

  async pullChanges(branchId: string, since: string): Promise<PullResult> {
    const sinceDate = new Date(since);

    const orders = await this.orderRepo.find({
      where: { branchId, updatedAt: MoreThan(sinceDate) },
      relations: ['items', 'items.modifiers'],
      order: { updatedAt: 'ASC' },
    });

    const products = await this.productRepo.find({
      where: { branchId, updatedAt: MoreThan(sinceDate) },
      relations: ['category', 'modifierGroups', 'modifierGroups.options'],
      order: { updatedAt: 'ASC' },
    });

    const inventoryItems = await this.inventoryRepo.find({
      where: { branchId, updatedAt: MoreThan(sinceDate) },
      order: { updatedAt: 'ASC' },
    });

    return {
      orders,
      products,
      inventoryItems,
      pulledAt: new Date().toISOString(),
    };
  }
}
