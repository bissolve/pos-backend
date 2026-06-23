import {
  Controller,
  Get,
  Query,
  UseGuards,
} from '@nestjs/common';
import {
  ApiTags,
  ApiBearerAuth,
  ApiOperation,
  ApiQuery,
} from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { ReportsService } from './reports.service';
import { CurrentUser } from '../auth/decorators/current-user.decorator';

type ReportPeriod = 'daily' | 'weekly' | 'monthly' | 'yearly';

@ApiTags('Reports')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('reports')
export class ReportsController {
  constructor(private readonly reportsService: ReportsService) {}

  @Get('sales')
  @ApiOperation({ summary: 'Get sales report for a given period' })
  @ApiQuery({ name: 'branchId', required: false })
  @ApiQuery({
    name: 'period',
    required: true,
    enum: ['daily', 'weekly', 'monthly', 'yearly'],
  })
  @ApiQuery({ name: 'date', required: false, description: 'ISO date string' })
  getSalesReport(
    @CurrentUser() user: { branchId: string },
    @Query('period') period: string,
    @Query('branchId') branchId?: string,
    @Query('date') date?: string,
  ) {
    const validPeriod: ReportPeriod = (['daily', 'weekly', 'monthly', 'yearly'] as const).includes(
      period as ReportPeriod,
    )
      ? (period as ReportPeriod)
      : 'daily';

    return this.reportsService.getSalesReport(
      branchId ?? user.branchId,
      validPeriod,
      date,
    );
  }

  @Get('top-products')
  @ApiOperation({ summary: 'Get top selling products' })
  @ApiQuery({ name: 'branchId', required: false })
  @ApiQuery({ name: 'limit', required: false, type: Number, example: 10 })
  @ApiQuery({ name: 'startDate', required: false })
  @ApiQuery({ name: 'endDate', required: false })
  getTopProducts(
    @CurrentUser() user: { branchId: string },
    @Query('branchId') branchId?: string,
    @Query('limit') limit?: string,
    @Query('startDate') startDate?: string,
    @Query('endDate') endDate?: string,
  ) {
    return this.reportsService.getTopProducts(
      branchId ?? user.branchId,
      limit ? parseInt(limit, 10) : 10,
      startDate,
      endDate,
    );
  }

  @Get('inventory')
  @ApiOperation({ summary: 'Get inventory status report' })
  @ApiQuery({ name: 'branchId', required: false })
  getInventoryReport(
    @CurrentUser() user: { branchId: string },
    @Query('branchId') branchId?: string,
  ) {
    return this.reportsService.getInventoryReport(branchId ?? user.branchId);
  }

  @Get('dashboard')
  @ApiOperation({ summary: 'Get dashboard stats for Flutter app' })
  @ApiQuery({ name: 'branchId', required: false })
  getDashboardStats(
    @CurrentUser() user: { branchId: string },
    @Query('branchId') branchId?: string,
  ) {
    return this.reportsService.getDashboardStats(branchId ?? user.branchId);
  }
}
