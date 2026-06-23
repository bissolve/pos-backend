import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { Order } from '../../database/entities/order.entity';
import { Product } from '../../database/entities/product.entity';
import { InventoryItem } from '../../database/entities/inventory-item.entity';
import { OrdersModule } from '../orders/orders.module';
import { ProductsModule } from '../products/products.module';
import { SyncService } from './sync.service';
import { SyncController } from './sync.controller';

@Module({
  imports: [
    TypeOrmModule.forFeature([Order, Product, InventoryItem]),
    OrdersModule,
    ProductsModule,
  ],
  providers: [SyncService],
  controllers: [SyncController],
})
export class SyncModule {}
