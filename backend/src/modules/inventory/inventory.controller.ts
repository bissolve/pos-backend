import {
  Controller,
  Get,
  Post,
  Put,
  Delete,
  Param,
  Body,
  Query,
  UseGuards,
  ParseUUIDPipe,
  ParseIntPipe,
  HttpCode,
  HttpStatus,
} from '@nestjs/common';
import {
  ApiTags,
  ApiBearerAuth,
  ApiOperation,
  ApiQuery,
  ApiParam,
} from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { InventoryService } from './inventory.service';
import { CreateInventoryItemDto } from './dto/create-inventory-item.dto';
import { AdjustStockDto } from './dto/adjust-stock.dto';
import { CurrentUser } from '../auth/decorators/current-user.decorator';

@ApiTags('Inventory')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('inventory')
export class InventoryController {
  constructor(private readonly inventoryService: InventoryService) {}

  @Get()
  @ApiOperation({ summary: 'List inventory items' })
  @ApiQuery({ name: 'branchId', required: false })
  @ApiQuery({ name: 'search', required: false })
  findAll(
    @CurrentUser() user: { branchId: string },
    @Query('branchId') branchId?: string,
    @Query('search') search?: string,
  ) {
    return this.inventoryService.findAll(branchId ?? user.branchId, search);
  }

  @Get('low-stock')
  @ApiOperation({ summary: 'Get items below low stock threshold' })
  @ApiQuery({ name: 'branchId', required: false })
  findLowStock(
    @CurrentUser() user: { branchId: string },
    @Query('branchId') branchId?: string,
  ) {
    return this.inventoryService.findLowStock(branchId ?? user.branchId);
  }

  @Post()
  @ApiOperation({ summary: 'Create an inventory item' })
  @HttpCode(HttpStatus.CREATED)
  create(
    @Body() dto: CreateInventoryItemDto,
    @CurrentUser() user: { branchId: string; franchiseId: string },
  ) {
    return this.inventoryService.create(user.franchiseId, user.branchId, dto);
  }

  @Get(':id/transactions')
  @ApiOperation({ summary: 'Get transaction history for an item' })
  @ApiQuery({ name: 'limit', required: false, type: Number })
  getTransactions(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: { branchId: string },
    @Query('limit') limit?: string,
  ) {
    return this.inventoryService.getTransactionHistory(
      id,
      user.branchId,
      limit ? parseInt(limit, 10) : 50,
    );
  }

  @Put(':id')
  @ApiOperation({ summary: 'Update an inventory item' })
  update(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: CreateInventoryItemDto,
    @CurrentUser() user: { branchId: string },
  ) {
    return this.inventoryService.update(id, user.branchId, dto);
  }

  @Post(':id/adjust')
  @ApiOperation({ summary: 'Adjust stock for an inventory item' })
  adjustStock(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AdjustStockDto,
    @CurrentUser() user: { branchId: string; franchiseId: string; id: string },
  ) {
    return this.inventoryService.adjustStock(
      id,
      user.branchId,
      user.franchiseId,
      user.id,
      dto,
    );
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Delete an inventory item' })
  @HttpCode(HttpStatus.NO_CONTENT)
  delete(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: { branchId: string },
  ) {
    return this.inventoryService.delete(id, user.branchId);
  }
}
