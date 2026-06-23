import { IsNumber, IsString, IsOptional, Min } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class CreateTableDto {
  @ApiProperty({ example: 1 })
  @IsNumber()
  @Min(1)
  tableNumber!: number;

  @ApiPropertyOptional({ example: 'Main Hall', default: 'Main Hall' })
  @IsString()
  @IsOptional()
  zone?: string;

  @ApiPropertyOptional({ example: 4, default: 4 })
  @IsNumber()
  @Min(1)
  @IsOptional()
  capacity?: number;
}
