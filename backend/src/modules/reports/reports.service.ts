import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Order } from '../../database/entities/order.entity';
import { OrderItem } from '../../database/entities/order-item.entity';
import { InventoryItem } from '../../database/entities/inventory-item.entity';

type ReportPeriod = 'daily' | 'weekly' | 'monthly' | 'yearly';

interface DateRange {
  start: Date;
  end: Date;
}

@Injectable()
export class ReportsService {
  constructor(
    @InjectRepository(Order)
    private readonly orderRepo: Repository<Order>,

    @InjectRepository(OrderItem)
    private readonly orderItemRepo: Repository<OrderItem>,

    @InjectRepository(InventoryItem)
    private readonly inventoryRepo: Repository<InventoryItem>,
  ) {}

  private getDateRange(period: ReportPeriod, date?: string): DateRange {
    const ref = date ? new Date(date) : new Date();

    const start = new Date(ref);
    const end = new Date(ref);

    switch (period) {
      case 'daily':
        start.setHours(0, 0, 0, 0);
        end.setHours(23, 59, 59, 999);
        break;
      case 'weekly': {
        const day = ref.getDay();
        start.setDate(ref.getDate() - day);
        start.setHours(0, 0, 0, 0);
        end.setDate(start.getDate() + 6);
        end.setHours(23, 59, 59, 999);
        break;
      }
      case 'monthly':
        start.setDate(1);
        start.setHours(0, 0, 0, 0);
        end.setMonth(ref.getMonth() + 1, 0);
        end.setHours(23, 59, 59, 999);
        break;
      case 'yearly':
        start.setMonth(0, 1);
        start.setHours(0, 0, 0, 0);
        end.setMonth(11, 31);
        end.setHours(23, 59, 59, 999);
        break;
    }

    return { start, end };
  }

  async getSalesReport(
    branchId: string,
    period: ReportPeriod,
    date?: string,
  ): Promise<{
    period: ReportPeriod;
    startDate: Date;
    endDate: Date;
    totalRevenue: number;
    orderCount: number;
    averageOrderValue: number;
    byChannel: Record<string, number>;
    byType: Record<string, number>;
  }> {
    const { start, end } = this.getDateRange(period, date);

    const orders = await this.orderRepo
      .createQueryBuilder('order')
      .where('order.branchId = :branchId', { branchId })
      .andWhere('order.isPaid = true')
      .andWhere('order.deletedAt IS NULL')
      .andWhere('order.createdAt BETWEEN :start AND :end', { start, end })
      .getMany();

    const itemsRevenue = await this.orderItemRepo
      .createQueryBuilder('item')
      .select('item.orderId', 'orderId')
      .addSelect(
        'SUM(CAST(item.unitPrice AS DECIMAL) * item.quantity)',
        'subtotal',
      )
      .innerJoin('item.order', 'order')
      .where('order.branchId = :branchId', { branchId })
      .andWhere('order.isPaid = true')
      .andWhere('order.deletedAt IS NULL')
      .andWhere('order.createdAt BETWEEN :start AND :end', { start, end })
      .groupBy('item.orderId')
      .getRawMany<{ orderId: string; subtotal: string }>();

    const revenueByOrder = new Map<string, number>();
    for (const row of itemsRevenue) {
      revenueByOrder.set(row.orderId, Number(row.subtotal));
    }

    let totalRevenue = 0;
    const byChannel: Record<string, number> = {};
    const byType: Record<string, number> = {};

    for (const order of orders) {
      const rev = revenueByOrder.get(order.id) ?? 0;
      const discount = Number(order.discountAmount ?? 0);
      const delivery = Number(order.deliveryFee ?? 0);
      const orderRevenue = rev - discount + delivery;
      totalRevenue += orderRevenue;

      byChannel[order.channel] = (byChannel[order.channel] ?? 0) + 1;
      byType[order.type] = (byType[order.type] ?? 0) + 1;
    }

    const orderCount = orders.length;
    const averageOrderValue = orderCount > 0 ? totalRevenue / orderCount : 0;

    return {
      period,
      startDate: start,
      endDate: end,
      totalRevenue,
      orderCount,
      averageOrderValue,
      byChannel,
      byType,
    };
  }

  async getTopProducts(
    branchId: string,
    limit: number,
    startDate?: string,
    endDate?: string,
  ): Promise<
    Array<{
      productId: string | null;
      name: string;
      totalQuantity: number;
      totalRevenue: number;
    }>
  > {
    const qb = this.orderItemRepo
      .createQueryBuilder('item')
      .select('item.productId', 'productId')
      .addSelect('item.name', 'name')
      .addSelect('SUM(item.quantity)', 'totalQuantity')
      .addSelect('SUM(CAST(item.unitPrice AS DECIMAL) * item.quantity)', 'totalRevenue')
      .innerJoin('item.order', 'order')
      .where('order.branchId = :branchId', { branchId })
      .andWhere('order.isPaid = true')
      .andWhere('order.deletedAt IS NULL')
      .groupBy('item.productId')
      .addGroupBy('item.name')
      .orderBy('SUM(item.quantity)', 'DESC')
      .limit(limit);

    if (startDate) {
      const start = new Date(startDate);
      qb.andWhere('order.createdAt >= :start', { start });
    }
    if (endDate) {
      const end = new Date(endDate);
      end.setHours(23, 59, 59, 999);
      qb.andWhere('order.createdAt <= :end', { end });
    }

    const rows = await qb.getRawMany<{
      productId: string | null;
      name: string;
      totalQuantity: string;
      totalRevenue: string;
    }>();

    return rows.map((r) => ({
      productId: r.productId,
      name: r.name,
      totalQuantity: Number(r.totalQuantity),
      totalRevenue: Number(r.totalRevenue),
    }));
  }

  async getInventoryReport(branchId: string): Promise<{
    items: Array<{
      id: string;
      name: string;
      currentStock: number;
      lowStockThreshold: number;
      unitCost: number;
      totalValue: number;
      status: 'ok' | 'low' | 'critical';
    }>;
    totalValue: number;
    lowStockCount: number;
    criticalCount: number;
  }> {
    const items = await this.inventoryRepo.find({
      where: { branchId },
      order: { name: 'ASC' },
    });

    let totalValue = 0;
    let lowStockCount = 0;
    let criticalCount = 0;

    const enriched = items.map((item) => {
      const currentStock = Number(item.currentStock);
      const threshold = Number(item.lowStockThreshold);
      const unitCost = Number(item.unitCost);
      const itemValue = currentStock * unitCost;
      totalValue += itemValue;

      let status: 'ok' | 'low' | 'critical' = 'ok';
      if (currentStock === 0) {
        status = 'critical';
        criticalCount++;
      } else if (currentStock <= threshold) {
        status = 'low';
        lowStockCount++;
      }

      return {
        id: item.id,
        name: item.name,
        currentStock,
        lowStockThreshold: threshold,
        unitCost,
        totalValue: itemValue,
        status,
      };
    });

    return { items: enriched, totalValue, lowStockCount, criticalCount };
  }

  async getDashboardStats(branchId: string): Promise<{
    today: {
      orderCount: number;
      revenue: number;
      averageOrderValue: number;
    };
    activeOrdersCount: number;
    lowStockCount: number;
    recentOrders: Order[];
  }> {
    const today = await this.getSalesReport(branchId, 'daily');

    const activeOrdersCount = await this.orderRepo.count({
      where: {
        branchId,
        isPaid: false,
      },
    });

    const lowStockCount = await this.inventoryRepo
      .createQueryBuilder('item')
      .where('item.branchId = :branchId', { branchId })
      .andWhere('item.deletedAt IS NULL')
      .andWhere(
        'CAST(item.currentStock AS DECIMAL) <= CAST(item.lowStockThreshold AS DECIMAL)',
      )
      .getCount();

    const recentOrders = await this.orderRepo.find({
      where: { branchId },
      relations: ['items'],
      order: { createdAt: 'DESC' },
      take: 10,
    });

    return {
      today: {
        orderCount: today.orderCount,
        revenue: today.totalRevenue,
        averageOrderValue: today.averageOrderValue,
      },
      activeOrdersCount,
      lowStockCount,
      recentOrders,
    };
  }
}
