import { Entity, Column, ManyToOne, OneToMany, JoinColumn } from 'typeorm';
import { BaseEntity } from './base.entity';
import { Franchise } from './franchise.entity';
import { RestaurantTable } from './restaurant-table.entity';
import { Order } from './order.entity';
import { User } from './user.entity';

@Entity('branches')
export class Branch extends BaseEntity {
  @Column({ type: 'uuid' })
  franchiseId: string;

  @Column({ type: 'varchar', length: 255 })
  name: string;

  @Column({ type: 'text', nullable: true })
  address: string | null;

  @Column({ type: 'varchar', length: 50, nullable: true })
  phone: string | null;

  @Column({ type: 'varchar', length: 255, nullable: true })
  email: string | null;

  @Column({ type: 'decimal', precision: 5, scale: 4, default: 0.05 })
  taxRate: number;

  @Column({ type: 'jsonb', nullable: true, default: '{}' })
  operatingHours: Record<string, unknown>;

  @ManyToOne(() => Franchise, (franchise) => franchise.branches, { onDelete: 'CASCADE' })
  @JoinColumn({ name: 'franchiseId' })
  franchise: Franchise;

  @OneToMany(() => RestaurantTable, (table) => table.branch)
  tables: RestaurantTable[];

  @OneToMany(() => Order, (order) => order.branch)
  orders: Order[];

  @OneToMany(() => User, (user) => user.branch)
  users: User[];
}
