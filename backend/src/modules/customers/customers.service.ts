import {
  Injectable,
  NotFoundException,
  ConflictException,
} from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, ILike, IsNull } from 'typeorm';
import { Customer } from '../../database/entities/customer.entity';
import { Order } from '../../database/entities/order.entity';
import { CreateCustomerDto } from './dto/create-customer.dto';

@Injectable()
export class CustomersService {
  constructor(
    @InjectRepository(Customer)
    private readonly customerRepo: Repository<Customer>,

    @InjectRepository(Order)
    private readonly orderRepo: Repository<Order>,
  ) {}

  async findAll(franchiseId: string, search?: string): Promise<Customer[]> {
    if (search) {
      return this.customerRepo.find({
        where: [
          { franchiseId, deletedAt: IsNull(), name: ILike(`%${search}%`) },
          { franchiseId, deletedAt: IsNull(), phone: ILike(`%${search}%`) },
        ],
        order: { name: 'ASC' },
      });
    }
    return this.customerRepo.find({
      where: { franchiseId, deletedAt: IsNull() },
      order: { name: 'ASC' },
    });
  }

  async findByPhone(phone: string, franchiseId: string): Promise<Customer | null> {
    return this.customerRepo.findOne({
      where: { phone, franchiseId, deletedAt: IsNull() },
    });
  }

  async findOne(id: string): Promise<Customer> {
    const customer = await this.customerRepo.findOne({
      where: { id, deletedAt: IsNull() },
    });
    if (!customer) throw new NotFoundException(`Customer ${id} not found`);
    return customer;
  }

  async create(dto: CreateCustomerDto): Promise<Customer> {
    const existing = await this.customerRepo.findOne({
      where: { phone: dto.phone, franchiseId: dto.franchiseId, deletedAt: IsNull() },
    });
    if (existing) {
      throw new ConflictException(
        `Customer with phone ${dto.phone} already exists`,
      );
    }

    const customer = this.customerRepo.create({
      franchiseId: dto.franchiseId,
      name: dto.name,
      phone: dto.phone,
      email: dto.email ?? null,
      loyaltyPoints: 0,
      totalSpent: 0,
      visitCount: 0,
    });
    return this.customerRepo.save(customer);
  }

  async update(id: string, dto: Partial<CreateCustomerDto>): Promise<Customer> {
    const customer = await this.findOne(id);
    Object.assign(customer, {
      ...(dto.name && { name: dto.name }),
      ...(dto.phone && { phone: dto.phone }),
      ...(dto.email !== undefined && { email: dto.email ?? null }),
    });
    return this.customerRepo.save(customer);
  }

  async getOrderHistory(id: string, branchId?: string): Promise<Order[]> {
    await this.findOne(id);

    const qb = this.orderRepo
      .createQueryBuilder('order')
      .leftJoinAndSelect('order.items', 'items')
      .where('order.customerId = :id', { id })
      .andWhere('order.deletedAt IS NULL')
      .orderBy('order.createdAt', 'DESC');

    if (branchId) {
      qb.andWhere('order.branchId = :branchId', { branchId });
    }

    return qb.getMany();
  }

  async addLoyaltyPoints(id: string, points: number): Promise<Customer> {
    const customer = await this.findOne(id);
    customer.loyaltyPoints = (customer.loyaltyPoints ?? 0) + points;
    return this.customerRepo.save(customer);
  }
}
