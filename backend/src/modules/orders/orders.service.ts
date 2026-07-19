import {
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Order, OrderStatus, OrderChannel } from '../../database/entities/order.entity';
import { OrderItem } from '../../database/entities/order-item.entity';
import { OrderItemModifier } from '../../database/entities/order-item-modifier.entity';
import { RestaurantTable, TableStatus } from '../../database/entities/restaurant-table.entity';
import { AuditLog } from '../../database/entities/audit-log.entity';
import { OrdersGateway } from './orders.gateway';
import { CreateOrderDto } from './dto/create-order.dto';

@Injectable()
export class OrdersService {
  constructor(
    @InjectRepository(Order)
    private readonly orderRepo: Repository<Order>,

    @InjectRepository(OrderItem)
    private readonly orderItemRepo: Repository<OrderItem>,

    @InjectRepository(OrderItemModifier)
    private readonly modifierRepo: Repository<OrderItemModifier>,

    @InjectRepository(RestaurantTable)
    private readonly tableRepo: Repository<RestaurantTable>,

    @InjectRepository(AuditLog)
    private readonly auditLogRepo: Repository<AuditLog>,

    private readonly ordersGateway: OrdersGateway,
  ) {}

  private generateOrderNumber(): string {
    const now = new Date();
    const datePart = now
      .toISOString()
      .slice(0, 10)
      .replace(/-/g, '');
    const rand = Math.floor(1000 + Math.random() * 9000);
    return `#${datePart}-${rand}`;
  }

  async create(
    branchId: string,
    franchiseId: string,
    userId: string | null,
    dto: CreateOrderDto,
  ): Promise<Order> {
    const orderNumber = this.generateOrderNumber();

    const order = this.orderRepo.create({
      branchId,
      franchiseId,
      orderNumber,
      channel: dto.channel,
      type: dto.type,
      tableId: dto.tableId ?? null,
      customerId: dto.customerId ?? null,
      customerName: dto.customerName ?? null,
      customerPhone: dto.customerPhone ?? null,
      notes: dto.notes ?? null,
      discountAmount: dto.discountAmount ?? 0,
      deliveryFee: dto.deliveryFee ?? 0,
      externalOrderId: dto.externalOrderId ?? null,
      status: OrderStatus.PENDING,
      isPaid: false,
    });

    const savedOrder = await this.orderRepo.save(order);

    for (const itemDto of dto.items) {
      const item = this.orderItemRepo.create({
        orderId: savedOrder.id,
        productId: itemDto.productId ?? null,
        name: itemDto.name,
        unitPrice: itemDto.unitPrice,
        quantity: itemDto.quantity,
        vatRate: itemDto.vatRate ?? 0.05,
        notes: itemDto.notes ?? null,
      });

      const savedItem = await this.orderItemRepo.save(item);

      if (itemDto.modifiers && itemDto.modifiers.length > 0) {
        const modifiers = itemDto.modifiers.map((m) =>
          this.modifierRepo.create({
            orderItemId: savedItem.id,
            name: m.name,
            priceAdjustment: m.priceAdjustment,
          }),
        );
        await this.modifierRepo.save(modifiers);
      }
    }

    if (dto.tableId) {
      await this.tableRepo.update(
        { id: dto.tableId, branchId },
        { status: TableStatus.OCCUPIED, currentOrderId: savedOrder.id },
      );
    }

    const fullOrder = await this.findOne(savedOrder.id, branchId);
    this.ordersGateway.emitNewOrder(branchId, fullOrder);

    await this.auditLogRepo.save(
      this.auditLogRepo.create({
        franchiseId,
        branchId,
        userId,
        action: 'CREATE',
        entityType: 'Order',
        entityId: savedOrder.id,
        oldValues: null,
        newValues: { orderNumber, status: OrderStatus.PENDING },
      }),
    );

    return fullOrder;
  }

  async findAll(
    branchId: string,
    filters: {
      status?: OrderStatus;
      channel?: OrderChannel;
      date?: string;
      isPaid?: boolean;
    } = {},
  ): Promise<Order[]> {
    const qb = this.orderRepo
      .createQueryBuilder('order')
      .leftJoinAndSelect('order.items', 'items')
      .leftJoinAndSelect('items.modifiers', 'modifiers')
      .leftJoinAndSelect('order.table', 'table')
      .where('order.branchId = :branchId', { branchId })
      .andWhere('order.deletedAt IS NULL')
      .orderBy('order.createdAt', 'DESC');

    if (filters.status) {
      qb.andWhere('order.status = :status', { status: filters.status });
    }
    if (filters.channel) {
      qb.andWhere('order.channel = :channel', { channel: filters.channel });
    }
    if (filters.date) {
      const start = new Date(filters.date);
      start.setHours(0, 0, 0, 0);
      const end = new Date(filters.date);
      end.setHours(23, 59, 59, 999);
      qb.andWhere('order.createdAt BETWEEN :start AND :end', { start, end });
    }
    if (filters.isPaid !== undefined) {
      qb.andWhere('order.isPaid = :isPaid', { isPaid: filters.isPaid });
    }

    return qb.getMany();
  }

  async findOne(id: string, branchId: string): Promise<Order> {
    const order = await this.orderRepo.findOne({
      where: { id, branchId },
      relations: ['items', 'items.modifiers', 'table'],
    });
    if (!order) {
      throw new NotFoundException(`Order ${id} not found`);
    }
    return order;
  }

  async updateStatus(
    id: string,
    branchId: string,
    userId: string,
    status: OrderStatus,
  ): Promise<Order> {
    const order = await this.findOne(id, branchId);
    const oldStatus = order.status;
    order.status = status;

    if (status === OrderStatus.COMPLETED && order.tableId) {
      await this.tableRepo.update(
        { id: order.tableId, branchId },
        { status: TableStatus.AVAILABLE, currentOrderId: null },
      );
    }

    const saved = await this.orderRepo.save(order);

    this.ordersGateway.emitOrderStatusChanged(branchId, id, status);

    await this.auditLogRepo.save(
      this.auditLogRepo.create({
        branchId,
        userId,
        action: 'UPDATE_STATUS',
        entityType: 'Order',
        entityId: id,
        oldValues: { status: oldStatus },
        newValues: { status },
      }),
    );

    return saved;
  }

  async markPaid(
    id: string,
    branchId: string,
    userId: string,
    paymentMethod: string,
  ): Promise<Order> {
    const order = await this.findOne(id, branchId);

    order.isPaid = true;
    order.paymentMethod = paymentMethod;
    order.status = OrderStatus.COMPLETED;

    if (order.tableId) {
      await this.tableRepo.update(
        { id: order.tableId, branchId },
        { status: TableStatus.AVAILABLE, currentOrderId: null },
      );
    }

    const saved = await this.orderRepo.save(order);

    this.ordersGateway.emitOrderStatusChanged(branchId, id, OrderStatus.COMPLETED);

    await this.auditLogRepo.save(
      this.auditLogRepo.create({
        branchId,
        userId,
        action: 'MARK_PAID',
        entityType: 'Order',
        entityId: id,
        oldValues: { isPaid: false },
        newValues: { isPaid: true, paymentMethod, status: OrderStatus.COMPLETED },
      }),
    );

    return saved;
  }

  async getActiveForTable(tableId: string, branchId: string): Promise<Order | null> {
    return this.orderRepo.findOne({
      where: {
        tableId,
        branchId,
        isPaid: false,
      },
      relations: ['items', 'items.modifiers'],
    });
  }

  async getTodayStats(branchId: string): Promise<{
    orderCount: number;
    revenue: number;
    avgOrderValue: number;
  }> {
    const start = new Date();
    start.setHours(0, 0, 0, 0);
    const end = new Date();
    end.setHours(23, 59, 59, 999);

    const result = await this.orderRepo
      .createQueryBuilder('order')
      .select('COUNT(order.id)', 'orderCount')
      .addSelect(
        'COALESCE(SUM(CAST(order.discountAmount AS DECIMAL)), 0)',
        'totalDiscount',
      )
      .where('order.branchId = :branchId', { branchId })
      .andWhere('order.isPaid = true')
      .andWhere('order.createdAt BETWEEN :start AND :end', { start, end })
      .andWhere('order.deletedAt IS NULL')
      .getRawOne<{ orderCount: string; totalDiscount: string }>();

    const items = await this.orderItemRepo
      .createQueryBuilder('item')
      .select('COALESCE(SUM(CAST(item.unitPrice AS DECIMAL) * item.quantity), 0)', 'revenue')
      .innerJoin('item.order', 'order')
      .where('order.branchId = :branchId', { branchId })
      .andWhere('order.isPaid = true')
      .andWhere('order.createdAt BETWEEN :start AND :end', { start, end })
      .andWhere('order.deletedAt IS NULL')
      .getRawOne<{ revenue: string }>();

    const orderCount = Number(result?.orderCount ?? 0);
    const revenue = Number(items?.revenue ?? 0);
    const avgOrderValue = orderCount > 0 ? revenue / orderCount : 0;

    return { orderCount, revenue, avgOrderValue };
  }

  async getChannelStats(
    branchId: string,
    startDate: string,
    endDate: string,
  ): Promise<Array<{ channel: string; orderCount: number; revenue: number }>> {
    const start = new Date(startDate);
    const end = new Date(endDate);
    end.setHours(23, 59, 59, 999);

    const rows = await this.orderRepo
      .createQueryBuilder('order')
      .select('order.channel', 'channel')
      .addSelect('COUNT(order.id)', 'orderCount')
      .where('order.branchId = :branchId', { branchId })
      .andWhere('order.isPaid = true')
      .andWhere('order.createdAt BETWEEN :start AND :end', { start, end })
      .andWhere('order.deletedAt IS NULL')
      .groupBy('order.channel')
      .getRawMany<{ channel: string; orderCount: string }>();

    return rows.map((r) => ({
      channel: r.channel,
      orderCount: Number(r.orderCount),
      revenue: 0,
    }));
  }
}
