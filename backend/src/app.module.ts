import { Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { TypeOrmModule } from '@nestjs/typeorm';
import { ThrottlerModule, ThrottlerGuard } from '@nestjs/throttler';
import { APP_GUARD } from '@nestjs/core';
import { DataSourceOptions } from 'typeorm';
import databaseConfig from './config/database.config';
import redisConfig from './config/redis.config';

// ─── Feature Modules ─────────────────────────────────────────────────────────
import { AuthModule } from './modules/auth/auth.module';
import { FranchiseModule } from './modules/franchise/franchise.module';
import { BranchModule } from './modules/branch/branch.module';
import { UsersModule } from './modules/users/users.module';
import { OrdersModule } from './modules/orders/orders.module';
import { ProductsModule } from './modules/products/products.module';
import { TablesModule } from './modules/tables/tables.module';
import { InventoryModule } from './modules/inventory/inventory.module';
import { WebhookModule } from './modules/webhook/webhook.module';
import { ReportsModule } from './modules/reports/reports.module';
import { CustomersModule } from './modules/customers/customers.module';
import { PaymentsModule } from './modules/payments/payments.module';
import { SyncModule } from './modules/sync/sync.module';
import { KdsModule } from './modules/kds/kds.module';
import { NotificationsModule } from './modules/notifications/notifications.module';
import { AuditModule } from './modules/audit/audit.module';
import { BillScanModule } from './modules/bill-scan/bill-scan.module';

@Module({
  imports: [
    // ─── Global Config ───────────────────────────────────────────────────────
    ConfigModule.forRoot({
      isGlobal: true,
      envFilePath: '.env',
      load: [databaseConfig, redisConfig],
    }),

    // ─── Rate Limiting ────────────────────────────────────────────────────────
    ThrottlerModule.forRoot([
      {
        ttl: 60_000,
        limit: 100,
      },
    ]),

    // ─── Database ─────────────────────────────────────────────────────────────
    TypeOrmModule.forRootAsync({
      imports: [ConfigModule],
      inject: [ConfigService],
      useFactory: (configService: ConfigService): DataSourceOptions => {
        const dbConfig = configService.get<DataSourceOptions>('database');
        if (!dbConfig) {
          throw new Error('Database configuration is missing');
        }
        return dbConfig;
      },
    }),

    // ─── Feature Modules ─────────────────────────────────────────────────────
    AuthModule,
    FranchiseModule,
    BranchModule,
    UsersModule,
    OrdersModule,
    ProductsModule,
    TablesModule,
    InventoryModule,
    WebhookModule,
    ReportsModule,
    CustomersModule,
    PaymentsModule,
    SyncModule,
    KdsModule,
    NotificationsModule,
    AuditModule,
    BillScanModule,
  ],
  providers: [
    // ─── Global Rate Limit Guard ─────────────────────────────────────────────
    {
      provide: APP_GUARD,
      useClass: ThrottlerGuard,
    },
  ],
})
export class AppModule {}
