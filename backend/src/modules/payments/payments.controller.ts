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
  Req,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth, ApiQuery } from '@nestjs/swagger';
import { IsNumber } from 'class-validator';
import { Request } from 'express';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { PaymentsService } from './payments.service';
import { CreatePaymentDto } from './dto/create-payment.dto';

class RefundDto {
  @IsNumber()
  amount: number;
}

interface JwtUser {
  franchiseId?: string;
  branchId?: string;
}

@ApiTags('Payments')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('payments')
export class PaymentsController {
  constructor(private readonly paymentsService: PaymentsService) {}

  @Post()
  @ApiOperation({ summary: 'Create a payment for an order' })
  create(@Req() req: Request, @Body() dto: CreatePaymentDto) {
    const user = req.user as JwtUser;
    return this.paymentsService.create(user.franchiseId ?? '', user.branchId ?? '', dto);
  }

  @Get('order/:orderId')
  @ApiOperation({ summary: 'Get all payments for an order' })
  findByOrder(@Param('orderId', ParseUUIDPipe) orderId: string) {
    return this.paymentsService.findByOrder(orderId);
  }

  @Patch(':id/refund')
  @ApiOperation({ summary: 'Refund a payment' })
  refund(@Param('id', ParseUUIDPipe) id: string, @Body() body: RefundDto) {
    return this.paymentsService.refund(id, body.amount);
  }

  @Get('stats')
  @ApiOperation({ summary: 'Get payment stats for a branch' })
  @ApiQuery({ name: 'branchId', required: true, type: String })
  @ApiQuery({ name: 'startDate', required: false, type: String })
  @ApiQuery({ name: 'endDate', required: false, type: String })
  getStats(
    @Query('branchId') branchId: string,
    @Query('startDate') startDate?: string,
    @Query('endDate') endDate?: string,
  ) {
    return this.paymentsService.getPaymentStats(branchId, startDate, endDate);
  }
}
