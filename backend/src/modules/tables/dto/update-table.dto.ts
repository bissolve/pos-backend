import { PartialType } from '@nestjs/swagger';
import { IsEnum, IsOptional } from 'class-validator';
import { ApiPropertyOptional } from '@nestjs/swagger';
import { CreateTableDto } from './create-table.dto';
import { TableStatus } from '../../../database/entities/restaurant-table.entity';

export class UpdateTableDto extends PartialType(CreateTableDto) {
  @ApiPropertyOptional({ enum: TableStatus })
  @IsEnum(TableStatus)
  @IsOptional()
  status?: TableStatus;
}
