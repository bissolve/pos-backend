import { Entity, Column, ManyToOne, OneToMany, JoinColumn } from 'typeorm';
import { BaseEntity } from './base.entity';
import { Branch } from './branch.entity';
import { Order } from './order.entity';

export enum TableStatus {
  AVAILABLE = 'available',
  OCCUPIED = 'occupied',
  RESERVED = 'reserved',
  CLEANING = 'cleaning',
}

@Entity('restaurant_tables')
export class RestaurantTable extends BaseEntity {
  @Column({ type: 'uuid', nullable: true })
  franchiseId: string | null;

  @Column({ type: 'uuid' })
  branchId: string;

  @Column({ type: 'varchar', length: 50 })
  tableNumber: string;

  @Column({ type: 'varchar', length: 100, default: 'Main Hall' })
  zone: string;

  @Column({ type: 'int', default: 4 })
  capacity: number;

  @Column({ type: 'enum', enum: TableStatus, default: TableStatus.AVAILABLE })
  status: TableStatus;

  @Column({ type: 'uuid', nullable: true })
  currentOrderId: string | null;

  @ManyToOne(() => Branch, (branch) => branch.tables, { onDelete: 'CASCADE' })
  @JoinColumn({ name: 'branchId' })
  branch: Branch;

  @OneToMany(() => Order, (order) => order.table)
  orders: Order[];
}
