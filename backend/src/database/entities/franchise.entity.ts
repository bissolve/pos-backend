import { Entity, Column, OneToMany } from 'typeorm';
import { BaseEntity } from './base.entity';
import { Branch } from './branch.entity';

@Entity('franchises')
export class Franchise extends BaseEntity {
  @Column({ type: 'varchar', length: 255 })
  name: string;

  @Column({ type: 'varchar', length: 255, unique: true })
  email: string;

  @Column({ type: 'varchar', length: 50, nullable: true })
  phone: string | null;

  @Column({ type: 'text', nullable: true })
  address: string | null;

  @Column({ type: 'varchar', length: 100, nullable: true })
  country: string | null;

  @Column({ type: 'varchar', length: 10, default: 'AED' })
  currency: string;

  @Column({ type: 'varchar', length: 100, default: 'Asia/Dubai' })
  timezone: string;

  @Column({ type: 'varchar', length: 100, nullable: true })
  subscriptionPlan: string | null;

  @Column({ type: 'timestamptz', nullable: true })
  subscriptionExpiresAt: Date | null;

  @Column({ type: 'jsonb', nullable: true, default: '{}' })
  settings: Record<string, unknown>;

  @OneToMany(() => Branch, (branch) => branch.franchise)
  branches: Branch[];
}
