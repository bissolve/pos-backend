import {
  IsString,
  IsArray,
  IsOptional,
  IsNumber,
  IsEnum,
  IsUUID,
  ValidateNested,
  Min,
} from 'class-validator';
import { Type } from 'class-transformer';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  OrderChannel,
  OrderType,
} from '../../orders/dto/create-order.dto';

export class SyncOrderItemModifierDto {
  @IsString()
  name!: string;

  @IsNumber()
  priceAdjustment!: number;
}

export class SyncOrderItemDto {
  @IsOptional()
  @IsUUID()
  productId?: string;

  @IsString()
  name!: string;

  @IsNumber()
  @Min(0)
  unitPrice!: number;

  @IsNumber()
  @Min(1)
  quantity!: number;

  @IsNumber()
  @IsOptional()
  vatRate?: number;

  @IsString()
  @IsOptional()
  notes?: string;

  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => SyncOrderItemModifierDto)
  @IsOptional()
  modifiers?: SyncOrderItemModifierDto[];
}

export class SyncOrderDto {
  @ApiProperty({ description: 'Device-generated local ID to prevent duplicates' })
  @IsString()
  localId!: string;

  @ApiPropertyOptional({ enum: OrderChannel })
  @IsEnum(OrderChannel)
  @IsOptional()
  channel?: OrderChannel;

  @ApiPropertyOptional({ enum: OrderType })
  @IsEnum(OrderType)
  @IsOptional()
  type?: OrderType;

  @ApiPropertyOptional()
  @IsUUID()
  @IsOptional()
  tableId?: string;

  @ApiPropertyOptional()
  @IsUUID()
  @IsOptional()
  customerId?: string;

  @ApiPropertyOptional()
  @IsString()
  @IsOptional()
  customerName?: string;

  @ApiPropertyOptional()
  @IsString()
  @IsOptional()
  customerPhone?: string;

  @ApiPropertyOptional()
  @IsString()
  @IsOptional()
  notes?: string;

  @ApiPropertyOptional()
  @IsNumber()
  @IsOptional()
  discountAmount?: number;

  @ApiPropertyOptional()
  @IsNumber()
  @IsOptional()
  deliveryFee?: number;

  @ApiPropertyOptional({ description: 'Display name of the waiter who took the order' })
  @IsString()
  @IsOptional()
  waiterName?: string;

  @ApiPropertyOptional({ description: 'Display name of the delivery boy who delivered the order' })
  @IsString()
  @IsOptional()
  deliveryBoyName?: string;

  @ApiProperty({ type: [SyncOrderItemDto] })
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => SyncOrderItemDto)
  items!: SyncOrderItemDto[];
}

export class SyncPayloadDto {
  @ApiProperty({ example: 'device-uuid-abc123' })
  @IsString()
  deviceId!: string;

  @ApiProperty({ example: 'uuid-of-branch' })
  @IsString()
  branchId!: string;

  @ApiPropertyOptional({ example: 'uuid-of-franchise' })
  @IsString()
  @IsOptional()
  franchiseId?: string;

  @ApiProperty({ example: '2026-06-23T00:00:00.000Z', description: 'ISO timestamp of last sync' })
  @IsString()
  lastSyncAt!: string;

  @ApiProperty({ type: [SyncOrderDto], description: 'Orders created offline' })
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => SyncOrderDto)
  orders!: SyncOrderDto[];
}
