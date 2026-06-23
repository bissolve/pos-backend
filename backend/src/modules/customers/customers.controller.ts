import {
  Controller,
  Get,
  Post,
  Put,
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
  ApiProperty,
} from '@nestjs/swagger';
import { IsNumber, Min } from 'class-validator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { CustomersService } from './customers.service';
import { CreateCustomerDto } from './dto/create-customer.dto';
import { CurrentUser } from '../auth/decorators/current-user.decorator';

class AddLoyaltyPointsDto {
  @ApiProperty({ example: 50 })
  @IsNumber()
  @Min(1)
  points!: number;
}

@ApiTags('Customers')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('customers')
export class CustomersController {
  constructor(private readonly customersService: CustomersService) {}

  @Get()
  @ApiOperation({ summary: 'List customers' })
  @ApiQuery({ name: 'franchiseId', required: false })
  @ApiQuery({ name: 'search', required: false })
  findAll(
    @CurrentUser() user: { franchiseId: string },
    @Query('franchiseId') franchiseId?: string,
    @Query('search') search?: string,
  ) {
    return this.customersService.findAll(franchiseId ?? user.franchiseId, search);
  }

  @Post()
  @ApiOperation({ summary: 'Create a customer' })
  @HttpCode(HttpStatus.CREATED)
  create(@Body() dto: CreateCustomerDto) {
    return this.customersService.create(dto);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get a customer by ID' })
  findOne(@Param('id', ParseUUIDPipe) id: string) {
    return this.customersService.findOne(id);
  }

  @Put(':id')
  @ApiOperation({ summary: 'Update a customer' })
  update(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: CreateCustomerDto,
  ) {
    return this.customersService.update(id, dto);
  }

  @Get(':id/orders')
  @ApiOperation({ summary: 'Get order history for a customer' })
  @ApiQuery({ name: 'branchId', required: false })
  getOrderHistory(
    @Param('id', ParseUUIDPipe) id: string,
    @Query('branchId') branchId?: string,
  ) {
    return this.customersService.getOrderHistory(id, branchId);
  }

  @Post(':id/loyalty')
  @ApiOperation({ summary: 'Add loyalty points to a customer' })
  addLoyaltyPoints(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() body: AddLoyaltyPointsDto,
  ) {
    return this.customersService.addLoyaltyPoints(id, body.points);
  }
}
