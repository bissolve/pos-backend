import { IsString, IsOptional, IsNumber, Min } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class CreateInventoryItemDto {
  @ApiProperty({ example: 'Tomatoes' })
  @IsString()
  name!: string;

  @ApiPropertyOptional({ example: 'kg', default: 'pcs' })
  @IsString()
  @IsOptional()
  unit?: string;

  @ApiPropertyOptional({ example: 5, description: 'Low stock threshold quantity' })
  @IsNumber()
  @Min(0)
  @IsOptional()
  lowStockThreshold?: number;

  @ApiPropertyOptional({ example: 2.5, description: 'Cost per unit' })
  @IsNumber()
  @Min(0)
  @IsOptional()
  unitCost?: number;

  @ApiPropertyOptional({ example: 'Produce', default: 'General' })
  @IsString()
  @IsOptional()
  category?: string;
}
