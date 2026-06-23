import { Entity, Column } from 'typeorm';
import { BaseEntity } from './base.entity';

@Entity('notifications')
export class Notification extends BaseEntity {
  @Column({ type: 'uuid', nullable: true })
  franchiseId: string | null;

  @Column({ type: 'uuid', nullable: true })
  branchId: string | null;

  @Column({ type: 'varchar', length: 100 })
  type: string;

  @Column({ type: 'varchar', length: 255 })
  title: string;

  @Column({ type: 'text' })
  body: string;

  @Column({ type: 'jsonb', nullable: true })
  data: Record<string, unknown> | null;

  @Column({ type: 'boolean', default: false })
  isRead: boolean;

  @Column({ type: 'varchar', length: 100, nullable: true })
  targetRole: string | null;
}
