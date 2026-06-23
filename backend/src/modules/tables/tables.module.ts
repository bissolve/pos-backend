import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { RestaurantTable } from '../../database/entities/restaurant-table.entity';
import { Order } from '../../database/entities/order.entity';
import { TablesService } from './tables.service';
import { TablesController } from './tables.controller';
import { OrdersModule } from '../orders/orders.module';

@Module({
  imports: [
    TypeOrmModule.forFeature([RestaurantTable, Order]),
    OrdersModule,
  ],
  providers: [TablesService],
  controllers: [TablesController],
  exports: [TablesService],
})
export class TablesModule {}
