import {
  IsEnum,
  IsOptional,
  IsString,
  IsNumber,
  IsArray,
  ValidateNested,
  IsUUID,
  Min,
} from 'class-validator';
import { Type } from 'class-transformer';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export enum OrderChannel {
  IN_HOUSE = 'in_house',
  TALABAT = 'talabat',
  ZOMATO = 'zomato',
  UBER_EATS = 'uber_eats',
  DELIVEROO = 'deliveroo',
  NOON_FOOD = 'noon_food',
  CAR_DELIVERY = 'car_delivery',
  PHONE = 'phone',
  WEBHOOK = 'webhook',
}

export enum OrderType {
  DINE_IN = 'dine_in',
  TAKEAWAY = 'takeaway',
  DELIVERY = 'delivery',
}

export class CreateOrderItemModifierDto {
  @ApiProperty({ example: 'Extra cheese' })
  @IsString()
  name!: string;

  @ApiProperty({ example: 1.5 })
  @IsNumber()
  priceAdjustment!: number;
}

export class CreateOrderItemDto {
  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  productId?: string;

  @ApiProperty({ example: 'Margherita Pizza' })
  @IsString()
  name!: string;

  @ApiProperty({ example: 12.5 })
  @IsNumber()
  @Min(0)
  unitPrice!: number;

  @ApiProperty({ example: 2 })
  @IsNumber()
  @Min(1)
  quantity!: number;

  @ApiPropertyOptional({ example: 0.05 })
  @IsNumber()
  @IsOptional()
  vatRate?: number;

  @ApiPropertyOptional()
  @IsString()
  @IsOptional()
  notes?: string;

  @ApiPropertyOptional({ type: [CreateOrderItemModifierDto] })
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => CreateOrderItemModifierDto)
  @IsOptional()
  modifiers?: CreateOrderItemModifierDto[];
}

export class CreateOrderDto {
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

  @ApiPropertyOptional({ example: 0 })
  @IsNumber()
  @IsOptional()
  discountAmount?: number;

  @ApiPropertyOptional({ example: 0 })
  @IsNumber()
  @IsOptional()
  deliveryFee?: number;

  @ApiPropertyOptional()
  @IsString()
  @IsOptional()
  externalOrderId?: string;

  @ApiProperty({ type: [CreateOrderItemDto] })
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => CreateOrderItemDto)
  items!: CreateOrderItemDto[];
}
