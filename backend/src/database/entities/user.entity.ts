import { Entity, Column, ManyToOne, JoinColumn } from 'typeorm';
import { BaseEntity } from './base.entity';
import { Franchise } from './franchise.entity';
import { Branch } from './branch.entity';

export enum UserRole {
  SUPER_ADMIN = 'super_admin',
  FRANCHISE_OWNER = 'franchise_owner',
  REGIONAL_MANAGER = 'regional_manager',
  BRANCH_MANAGER = 'branch_manager',
  CASHIER = 'cashier',
  KITCHEN_STAFF = 'kitchen_staff',
  INVENTORY_MANAGER = 'inventory_manager',
}

@Entity('users')
export class User extends BaseEntity {
  @Column({ type: 'uuid', nullable: true })
  franchiseId: string | null;

  @Column({ type: 'uuid', nullable: true })
  branchId: string | null;

  @Column({ type: 'varchar', length: 255, unique: true })
  email: string;

  @Column({ type: 'varchar', select: false })
  password: string;

  @Column({ type: 'varchar', length: 100 })
  firstName: string;

  @Column({ type: 'varchar', length: 100 })
  lastName: string;

  @Column({ type: 'enum', enum: UserRole, default: UserRole.CASHIER })
  role: UserRole;

  @Column({ type: 'varchar', length: 4, nullable: true, select: false })
  pin: string | null;

  @Column({ type: 'timestamptz', nullable: true })
  lastLoginAt: Date | null;

  @ManyToOne(() => Franchise, { nullable: true, onDelete: 'SET NULL' })
  @JoinColumn({ name: 'franchiseId' })
  franchise: Franchise | null;

  @ManyToOne(() => Branch, (branch) => branch.users, { nullable: true, onDelete: 'SET NULL' })
  @JoinColumn({ name: 'branchId' })
  branch: Branch | null;
}
