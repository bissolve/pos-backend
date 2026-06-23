import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, IsNull } from 'typeorm';
import {
  RestaurantTable,
  TableStatus,
} from '../../database/entities/restaurant-table.entity';
import { Order } from '../../database/entities/order.entity';
import { OrdersGateway } from '../orders/orders.gateway';
import { CreateTableDto } from './dto/create-table.dto';
import { UpdateTableDto } from './dto/update-table.dto';

export interface FloorZone {
  zone: string;
  tables: (RestaurantTable & { currentOrder?: Order | null })[];
}

@Injectable()
export class TablesService {
  constructor(
    @InjectRepository(RestaurantTable)
    private readonly tableRepo: Repository<RestaurantTable>,

    @InjectRepository(Order)
    private readonly orderRepo: Repository<Order>,

    private readonly ordersGateway: OrdersGateway,
  ) {}

  async findAll(branchId: string): Promise<RestaurantTable[]> {
    return this.tableRepo.find({
      where: { branchId, deletedAt: IsNull() },
      order: { tableNumber: 'ASC' },
    });
  }

  async findOne(id: string, branchId: string): Promise<RestaurantTable> {
    const table = await this.tableRepo.findOne({
      where: { id, branchId, deletedAt: IsNull() },
    });
    if (!table) throw new NotFoundException(`Table ${id} not found`);
    return table;
  }

  async create(
    franchiseId: string,
    branchId: string,
    dto: CreateTableDto,
  ): Promise<RestaurantTable> {
    const table = this.tableRepo.create({
      franchiseId,
      branchId,
      tableNumber: String(dto.tableNumber),
      zone: dto.zone ?? 'Main Hall',
      capacity: dto.capacity ?? 4,
      status: TableStatus.AVAILABLE,
    });
    return this.tableRepo.save(table);
  }

  async update(
    id: string,
    branchId: string,
    dto: UpdateTableDto,
  ): Promise<RestaurantTable> {
    const table = await this.findOne(id, branchId);
    const oldStatus = table.status;

    Object.assign(table, {
      ...(dto.tableNumber !== undefined && { tableNumber: String(dto.tableNumber) }),
      ...(dto.zone !== undefined && { zone: dto.zone }),
      ...(dto.capacity !== undefined && { capacity: dto.capacity }),
      ...(dto.status !== undefined && { status: dto.status }),
    });

    const saved = await this.tableRepo.save(table);

    if (dto.status && dto.status !== oldStatus) {
      this.ordersGateway.emitTableStatusChanged(branchId, id, dto.status);
    }

    return saved;
  }

  async setStatus(
    id: string,
    branchId: string,
    status: TableStatus,
    currentOrderId?: string,
  ): Promise<RestaurantTable> {
    const table = await this.findOne(id, branchId);
    table.status = status;
    table.currentOrderId = currentOrderId ?? null;
    const saved = await this.tableRepo.save(table);
    this.ordersGateway.emitTableStatusChanged(branchId, id, status);
    return saved;
  }

  async delete(id: string, branchId: string): Promise<void> {
    const table = await this.findOne(id, branchId);
    await this.tableRepo.softDelete(table.id);
  }

  async getFloorPlan(branchId: string): Promise<FloorZone[]> {
    const tables = await this.tableRepo.find({
      where: { branchId, deletedAt: IsNull() },
      order: { zone: 'ASC', tableNumber: 'ASC' },
    });

    const activeOrders = await this.orderRepo
      .createQueryBuilder('order')
      .where('order.branchId = :branchId', { branchId })
      .andWhere('order.isPaid = false')
      .andWhere('order.deletedAt IS NULL')
      .andWhere('order.tableId IS NOT NULL')
      .getMany();

    const orderByTableId = new Map<string, Order>();
    for (const order of activeOrders) {
      if (order.tableId) orderByTableId.set(order.tableId, order);
    }

    const zoneMap = new Map<string, FloorZone>();

    for (const table of tables) {
      const zone = table.zone || 'Main Hall';
      if (!zoneMap.has(zone)) {
        zoneMap.set(zone, { zone, tables: [] });
      }
      const enriched = Object.assign(table, {
        currentOrder: orderByTableId.get(table.id) ?? null,
      });
      zoneMap.get(zone)!.tables.push(enriched);
    }

    return Array.from(zoneMap.values());
  }
}
