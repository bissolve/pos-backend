import { IsEnum, IsNumber, IsOptional, IsString, Min } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { InventoryTransactionType } from '../../../database/entities/inventory-transaction.entity';

export class AdjustStockDto {
  @ApiProperty({ enum: InventoryTransactionType, example: InventoryTransactionType.IN })
  @IsEnum(InventoryTransactionType)
  type!: InventoryTransactionType;

  @ApiProperty({ example: 10, description: 'Quantity to adjust (positive value)' })
  @IsNumber()
  @Min(0)
  quantity!: number;

  @ApiPropertyOptional({ example: 'Weekly restock' })
  @IsString()
  @IsOptional()
  notes?: string;
}
