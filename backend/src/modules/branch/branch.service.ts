import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Branch } from '../../database/entities/branch.entity';
import { Order, OrderStatus } from '../../database/entities/order.entity';
import { CreateBranchDto } from './dto/create-branch.dto';

@Injectable()
export class BranchService {
  constructor(
    @InjectRepository(Branch)
    private readonly branchRepository: Repository<Branch>,
    @InjectRepository(Order)
    private readonly orderRepository: Repository<Order>,
  ) {}

  async findAll(franchiseId: string): Promise<Branch[]> {
    return this.branchRepository.find({ where: { franchiseId, isActive: true } });
  }

  async findOne(id: string, franchiseId?: string): Promise<Branch> {
    const where: Record<string, string> = { id };
    if (franchiseId) {
      where.franchiseId = franchiseId;
    }
    const branch = await this.branchRepository.findOne({ where });
    if (!branch) {
      throw new NotFoundException(`Branch with id ${id} not found`);
    }
    return branch;
  }

  async create(dto: CreateBranchDto): Promise<Branch> {
    const branch = this.branchRepository.create(dto);
    return this.branchRepository.save(branch);
  }

  async update(id: string, dto: Partial<CreateBranchDto>): Promise<Branch> {
    const branch = await this.findOne(id);
    Object.assign(branch, dto);
    await this.branchRepository.save(branch);
    return this.findOne(id);
  }

  async deactivate(id: string): Promise<{ message: string }> {
    await this.findOne(id);
    await this.branchRepository.update(id, { isActive: false });
    return { message: `Branch ${id} deactivated` };
  }

  async getBranchStats(id: string): Promise<{
    todayRevenue: number;
    totalOrders: number;
    activeOrders: number;
  }> {
    await this.findOne(id);

    const startOfToday = new Date();
    startOfToday.setHours(0, 0, 0, 0);
    const endOfToday = new Date();
    endOfToday.setHours(23, 59, 59, 999);

    const totalOrders = await this.orderRepository.count({ where: { branchId: id } });

    const activeOrders = await this.orderRepository.count({
      where: [
        { branchId: id, status: OrderStatus.PENDING },
        { branchId: id, status: OrderStatus.CONFIRMED },
        { branchId: id, status: OrderStatus.PREPARING },
        { branchId: id, status: OrderStatus.READY },
      ],
    });

    const todayRevenueResult = await this.orderRepository
      .createQueryBuilder('order')
      .select('SUM(order.totalAmount)', 'total')
      .where('order.branchId = :id', { id })
      .andWhere('order.isPaid = true')
      .andWhere('order.createdAt BETWEEN :start AND :end', {
        start: startOfToday.toISOString(),
        end: endOfToday.toISOString(),
      })
      .getRawOne<{ total: string | null }>();

    const todayRevenue = parseFloat(todayRevenueResult?.total ?? '0') || 0;

    return { todayRevenue, totalOrders, activeOrders };
  }
}
