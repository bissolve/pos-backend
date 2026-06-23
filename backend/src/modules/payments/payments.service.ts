import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Payment, PaymentStatus } from '../../database/entities/payment.entity';
import { Order, OrderStatus } from '../../database/entities/order.entity';
import { CreatePaymentDto } from './dto/create-payment.dto';

export interface PaymentStat {
  method: string;
  totalAmount: number;
  count: number;
}

@Injectable()
export class PaymentsService {
  constructor(
    @InjectRepository(Payment)
    private readonly paymentRepository: Repository<Payment>,
    @InjectRepository(Order)
    private readonly orderRepository: Repository<Order>,
  ) {}

  async create(franchiseId: string, branchId: string, dto: CreatePaymentDto): Promise<Payment> {
    const order = await this.orderRepository.findOne({ where: { id: dto.orderId } });
    if (!order) {
      throw new NotFoundException(`Order with id ${dto.orderId} not found`);
    }

    const payment = this.paymentRepository.create({
      ...dto,
      franchiseId,
      branchId,
      status: PaymentStatus.COMPLETED,
      processedAt: new Date(),
    });
    const saved = await this.paymentRepository.save(payment);

    const allPayments = await this.paymentRepository.find({ where: { orderId: dto.orderId, status: PaymentStatus.COMPLETED } });
    const totalPaid = allPayments.reduce((sum, p) => sum + parseFloat(p.amount as unknown as string), 0);

    const orderWithItems = await this.orderRepository
      .createQueryBuilder('order')
      .leftJoinAndSelect('order.items', 'item')
      .where('order.id = :id', { id: dto.orderId })
      .getOne();

    const orderTotal = orderWithItems?.items?.reduce(
      (sum, item) =>
        sum + parseFloat(item.unitPrice as unknown as string) * item.quantity,
      0,
    ) ?? 0;

    if (totalPaid >= orderTotal && orderTotal > 0) {
      await this.orderRepository.update(dto.orderId, {
        isPaid: true,
        status: OrderStatus.COMPLETED,
      });
    }

    return saved;
  }

  async findByOrder(orderId: string): Promise<Payment[]> {
    return this.paymentRepository.find({ where: { orderId } });
  }

  async refund(id: string, amount: number): Promise<Payment> {
    const payment = await this.paymentRepository.findOne({ where: { id } });
    if (!payment) {
      throw new NotFoundException(`Payment with id ${id} not found`);
    }
    payment.status = PaymentStatus.REFUNDED;
    payment.refundedAmount = amount;
    return this.paymentRepository.save(payment);
  }

  async getPaymentStats(
    branchId: string,
    startDate?: string,
    endDate?: string,
  ): Promise<PaymentStat[]> {
    const qb = this.paymentRepository
      .createQueryBuilder('payment')
      .select('payment.method', 'method')
      .addSelect('SUM(payment.amount)', 'totalAmount')
      .addSelect('COUNT(payment.id)', 'count')
      .where('payment.branchId = :branchId', { branchId })
      .andWhere('payment.status = :status', { status: PaymentStatus.COMPLETED })
      .groupBy('payment.method');

    if (startDate) {
      qb.andWhere('payment.processedAt >= :startDate', { startDate });
    }
    if (endDate) {
      qb.andWhere('payment.processedAt <= :endDate', { endDate });
    }

    const raw = await qb.getRawMany<{ method: string; totalAmount: string; count: string }>();
    return raw.map((r) => ({
      method: r.method,
      totalAmount: parseFloat(r.totalAmount) || 0,
      count: parseInt(r.count, 10) || 0,
    }));
  }
}
