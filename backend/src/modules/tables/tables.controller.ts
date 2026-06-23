import {
  Controller,
  Get,
  Post,
  Put,
  Delete,
  Patch,
  Param,
  Body,
  Query,
  UseGuards,
  ParseUUIDPipe,
  HttpCode,
  HttpStatus,
} from '@nestjs/common';
import {
  ApiTags,
  ApiBearerAuth,
  ApiOperation,
  ApiQuery,
  ApiPropertyOptional,
} from '@nestjs/swagger';
import { IsEnum, IsOptional, IsString } from 'class-validator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { TablesService } from './tables.service';
import { CreateTableDto } from './dto/create-table.dto';
import { UpdateTableDto } from './dto/update-table.dto';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { TableStatus } from '../../database/entities/restaurant-table.entity';

class SetTableStatusDto {
  @ApiPropertyOptional({ enum: TableStatus })
  @IsEnum(TableStatus)
  status!: TableStatus;

  @ApiPropertyOptional()
  @IsString()
  @IsOptional()
  currentOrderId?: string;
}

@ApiTags('Tables')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('tables')
export class TablesController {
  constructor(private readonly tablesService: TablesService) {}

  @Get()
  @ApiOperation({ summary: 'List all tables' })
  @ApiQuery({ name: 'branchId', required: false })
  findAll(
    @CurrentUser() user: { branchId: string },
    @Query('branchId') branchId?: string,
  ) {
    return this.tablesService.findAll(branchId ?? user.branchId);
  }

  @Get('floor-plan')
  @ApiOperation({ summary: 'Get floor plan grouped by zone' })
  @ApiQuery({ name: 'branchId', required: false })
  getFloorPlan(
    @CurrentUser() user: { branchId: string },
    @Query('branchId') branchId?: string,
  ) {
    return this.tablesService.getFloorPlan(branchId ?? user.branchId);
  }

  @Post()
  @ApiOperation({ summary: 'Create a table' })
  @HttpCode(HttpStatus.CREATED)
  create(
    @Body() dto: CreateTableDto,
    @CurrentUser() user: { branchId: string; franchiseId: string },
  ) {
    return this.tablesService.create(user.franchiseId, user.branchId, dto);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get a single table' })
  findOne(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: { branchId: string },
  ) {
    return this.tablesService.findOne(id, user.branchId);
  }

  @Put(':id')
  @ApiOperation({ summary: 'Update a table' })
  update(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateTableDto,
    @CurrentUser() user: { branchId: string },
  ) {
    return this.tablesService.update(id, user.branchId, dto);
  }

  @Patch(':id/status')
  @ApiOperation({ summary: 'Set table status' })
  setStatus(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() body: SetTableStatusDto,
    @CurrentUser() user: { branchId: string },
  ) {
    return this.tablesService.setStatus(
      id,
      user.branchId,
      body.status,
      body.currentOrderId,
    );
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Delete a table' })
  @HttpCode(HttpStatus.NO_CONTENT)
  delete(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: { branchId: string },
  ) {
    return this.tablesService.delete(id, user.branchId);
  }
}
