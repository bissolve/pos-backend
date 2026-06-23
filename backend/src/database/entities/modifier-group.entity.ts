import { Entity, Column, ManyToOne, OneToMany, JoinColumn } from 'typeorm';
import { BaseEntity } from './base.entity';
import { Product } from './product.entity';
import { ModifierOption } from './modifier-option.entity';

@Entity('modifier_groups')
export class ModifierGroup extends BaseEntity {
  @Column({ type: 'uuid' })
  productId: string;

  @Column({ type: 'varchar', length: 255 })
  name: string;

  @Column({ type: 'boolean', default: false })
  isRequired: boolean;

  @Column({ type: 'boolean', default: false })
  isMultiSelect: boolean;

  @ManyToOne(() => Product, (product) => product.modifierGroups, { onDelete: 'CASCADE' })
  @JoinColumn({ name: 'productId' })
  product: Product;

  @OneToMany(() => ModifierOption, (option) => option.group)
  options: ModifierOption[];
}
