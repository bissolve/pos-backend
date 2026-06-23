import {
  Controller,
  Get,
  Post,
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
  ApiParam,
} from '@nestjs/swagger';
import { IsString } from 'class-validator';
import { ApiProperty } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { OrdersService } from './orders.service';
import { CreateOrderDto } from './dto/create-order.dto';
import { UpdateOrderStatusDto } from './dto/update-order-status.dto';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { OrderStatus, OrderChannel } from '../../database/entities/order.entity';

class MarkPaidDto {
  @ApiProperty({ example: 'cash' })
  @IsString()
  paymentMethod!: string;
}

@ApiTags('Orders')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('orders')
export class OrdersController {
  constructor(private readonly ordersService: OrdersService) {}

  @Post()
  @ApiOperation({ summary: 'Create a new order' })
  @HttpCode(HttpStatus.CREATED)
  create(
    @Body() dto: CreateOrderDto,
    @CurrentUser() user: { branchId: string; franchiseId: string; id: string },
  ) {
    return this.ordersService.create(user.branchId, user.franchiseId, user.id, dto);
  }

  @Get()
  @ApiOperation({ summary: 'List orders with optional filters' })
  @ApiQuery({ name: 'status', enum: OrderStatus, required: false })
  @ApiQuery({ name: 'channel', enum: OrderChannel, required: false })
  @ApiQuery({ name: 'date', required: false, description: 'ISO date string YYYY-MM-DD' })
  @ApiQuery({ name: 'isPaid', required: false, type: Boolean })
  findAll(
    @CurrentUser() user: { branchId: string },
    @Query('status') status?: OrderStatus,
    @Query('channel') channel?: OrderChannel,
    @Query('date') date?: string,
    @Query('isPaid') isPaid?: string,
  ) {
    const isPaidBool = isPaid !== undefined ? isPaid === 'true' : undefined;
    return this.ordersService.findAll(user.branchId, { status, channel, date, isPaid: isPaidBool });
  }

  @Get('active-table/:tableId')
  @ApiOperation({ summary: 'Get active order for a table' })
  @ApiParam({ name: 'tableId' })
  getActiveForTable(
    @Param('tableId', ParseUUIDPipe) tableId: string,
    @CurrentUser() user: { branchId: string },
  ) {
    return this.ordersService.getActiveForTable(tableId, user.branchId);
  }

  @Get('stats/today')
  @ApiOperation({ summary: "Get today's order statistics" })
  getTodayStats(@CurrentUser() user: { branchId: string }) {
    return this.ordersService.getTodayStats(user.branchId);
  }

  @Get('stats/channels')
  @ApiOperation({ summary: 'Get order counts grouped by channel' })
  @ApiQuery({ name: 'startDate', required: true })
  @ApiQuery({ name: 'endDate', required: true })
  getChannelStats(
    @CurrentUser() user: { branchId: string },
    @Query('startDate') startDate: string,
    @Query('endDate') endDate: string,
  ) {
    return this.ordersService.getChannelStats(user.branchId, startDate, endDate);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get a single order by ID' })
  findOne(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: { branchId: string },
  ) {
    return this.ordersService.findOne(id, user.branchId);
  }

  @Patch(':id/status')
  @ApiOperation({ summary: 'Update order status' })
  updateStatus(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateOrderStatusDto,
    @CurrentUser() user: { branchId: string; id: string },
  ) {
    return this.ordersService.updateStatus(id, user.branchId, user.id, dto.status);
  }

  @Patch(':id/pay')
  @ApiOperation({ summary: 'Mark order as paid' })
  markPaid(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() body: MarkPaidDto,
    @CurrentUser() user: { branchId: string; id: string },
  ) {
    return this.ordersService.markPaid(id, user.branchId, user.id, body.paymentMethod);
  }
}
