import { Entity, Column, OneToMany } from 'typeorm';
import { BaseEntity } from './base.entity';
import { InventoryTransaction } from './inventory-transaction.entity';

@Entity('inventory_items')
export class InventoryItem extends BaseEntity {
  @Column({ type: 'uuid', nullable: true })
  franchiseId: string | null;

  @Column({ type: 'uuid', nullable: true })
  branchId: string | null;

  @Column({ type: 'varchar', length: 255 })
  name: string;

  @Column({ type: 'varchar', length: 50, default: 'pcs' })
  unit: string;

  @Column({ type: 'decimal', precision: 12, scale: 3, default: 0 })
  currentStock: number;

  @Column({ type: 'decimal', precision: 12, scale: 3, default: 5 })
  lowStockThreshold: number;

  @Column({ type: 'decimal', precision: 10, scale: 2, default: 0 })
  unitCost: number;

  @Column({ type: 'varchar', length: 100, default: 'General' })
  category: string;

  @OneToMany(() => InventoryTransaction, (tx) => tx.item)
  transactions: InventoryTransaction[];
}
