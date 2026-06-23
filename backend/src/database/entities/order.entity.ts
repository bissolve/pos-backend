import { Entity, Column, ManyToOne, OneToMany, JoinColumn } from 'typeorm';
import { BaseEntity } from './base.entity';
import { Branch } from './branch.entity';
import { RestaurantTable } from './restaurant-table.entity';
import { OrderItem } from './order-item.entity';
import { Payment } from './payment.entity';

export enum OrderChannel {
  IN_HOUSE = 'in_house',
  TALABAT = 'talabat',
  ZOMATO = 'zomato',
  UBER_EATS = 'uber_eats',
  DELIVEROO = 'deliveroo',
  NOON_FOOD = 'noon_food',
  CAR_DELIVERY = 'car_delivery',
  PHONE = 'phone',
  WEBHOOK = 'webhook',
}

export enum OrderType {
  DINE_IN = 'dine_in',
  TAKEAWAY = 'takeaway',
  DELIVERY = 'delivery',
}

export enum OrderStatus {
  PENDING = 'pending',
  CONFIRMED = 'confirmed',
  PREPARING = 'preparing',
  READY = 'ready',
  COMPLETED = 'completed',
  CANCELLED = 'cancelled',
}

@Entity('orders')
export class Order extends BaseEntity {
  @Column({ type: 'uuid', nullable: true })
  franchiseId: string | null;

  @Column({ type: 'uuid' })
  branchId: string;

  @Column({ type: 'varchar', length: 50, unique: true })
  orderNumber: string;

  @Column({ type: 'enum', enum: OrderChannel, default: OrderChannel.IN_HOUSE })
  channel: OrderChannel;

  @Column({ type: 'enum', enum: OrderType, default: OrderType.DINE_IN })
  type: OrderType;

  @Column({ type: 'enum', enum: OrderStatus, default: OrderStatus.PENDING })
  status: OrderStatus;

  @Column({ type: 'uuid', nullable: true })
  tableId: string | null;

  @Column({ type: 'uuid', nullable: true })
  customerId: string | null;

  @Column({ type: 'varchar', length: 255, nullable: true })
  customerName: string | null;

  @Column({ type: 'varchar', length: 50, nullable: true })
  customerPhone: string | null;

  @Column({ type: 'text', nullable: true })
  notes: string | null;

  @Column({ type: 'varchar', length: 100, nullable: true })
  paymentMethod: string | null;

  @Column({ type: 'boolean', default: false })
  isPaid: boolean;

  @Column({ type: 'decimal', precision: 10, scale: 2, default: 0 })
  discountAmount: number;

  @Column({ type: 'decimal', precision: 10, scale: 2, default: 0 })
  deliveryFee: number;

  @Column({ type: 'varchar', length: 255, nullable: true })
  externalOrderId: string | null;

  @Column({ type: 'timestamptz', nullable: true })
  syncedAt: Date | null;

  @ManyToOne(() => Branch, (branch) => branch.orders, { onDelete: 'RESTRICT' })
  @JoinColumn({ name: 'branchId' })
  branch: Branch;

  @ManyToOne(() => RestaurantTable, (table) => table.orders, { nullable: true, onDelete: 'SET NULL' })
  @JoinColumn({ name: 'tableId' })
  table: RestaurantTable | null;

  @OneToMany(() => OrderItem, (item) => item.order, { cascade: true })
  items: OrderItem[];

  @OneToMany(() => Payment, (payment) => payment.order, { cascade: true })
  payments: Payment[];
}
