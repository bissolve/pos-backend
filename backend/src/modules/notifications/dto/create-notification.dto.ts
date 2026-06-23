import { IsString, IsOptional, IsUUID, IsObject } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class CreateNotificationDto {
  @ApiProperty({ example: 'uuid-of-franchise' })
  @IsUUID()
  franchiseId!: string;

  @ApiPropertyOptional({ example: 'uuid-of-branch' })
  @IsUUID()
  @IsOptional()
  branchId?: string;

  @ApiProperty({ example: 'low_stock' })
  @IsString()
  type!: string;

  @ApiProperty({ example: 'Low Stock Alert' })
  @IsString()
  title!: string;

  @ApiProperty({ example: 'Tomatoes is running low (2 kg remaining)' })
  @IsString()
  body!: string;

  @ApiPropertyOptional()
  @IsObject()
  @IsOptional()
  data?: Record<string, unknown>;

  @ApiPropertyOptional({ example: 'manager' })
  @IsString()
  @IsOptional()
  targetRole?: string;
}
