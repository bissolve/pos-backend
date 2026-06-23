import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { Order } from '../../database/entities/order.entity';
import { OrderItem } from '../../database/entities/order-item.entity';
import { OrderItemModifier } from '../../database/entities/order-item-modifier.entity';
import { RestaurantTable } from '../../database/entities/restaurant-table.entity';
import { Customer } from '../../database/entities/customer.entity';
import { AuditLog } from '../../database/entities/audit-log.entity';
import { OrdersService } from './orders.service';
import { OrdersController } from './orders.controller';
import { OrdersGateway } from './orders.gateway';

@Module({
  imports: [
    TypeOrmModule.forFeature([
      Order,
      OrderItem,
      OrderItemModifier,
      RestaurantTable,
      Customer,
      AuditLog,
    ]),
  ],
  providers: [OrdersService, OrdersGateway],
  controllers: [OrdersController],
  exports: [OrdersService, OrdersGateway],
})
export class OrdersModule {}
