import { Entity, Column, ManyToOne, JoinColumn } from 'typeorm';
import { BaseEntity } from './base.entity';
import { ModifierGroup } from './modifier-group.entity';

@Entity('modifier_options')
export class ModifierOption extends BaseEntity {
  @Column({ type: 'uuid' })
  groupId: string;

  @Column({ type: 'varchar', length: 255 })
  name: string;

  @Column({ type: 'decimal', precision: 10, scale: 2, default: 0 })
  priceAdjustment: number;

  @ManyToOne(() => ModifierGroup, (group) => group.options, { onDelete: 'CASCADE' })
  @JoinColumn({ name: 'groupId' })
  group: ModifierGroup;
}
