import {
  Controller,
  Get,
  Post,
  Put,
  Patch,
  Param,
  Body,
  UseGuards,
  ParseUUIDPipe,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { FranchiseService } from './franchise.service';
import { CreateFranchiseDto } from './dto/create-franchise.dto';

@ApiTags('Franchise')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('franchise')
export class FranchiseController {
  constructor(private readonly franchiseService: FranchiseService) {}

  @Get()
  @ApiOperation({ summary: 'List all active franchises' })
  findAll() {
    return this.franchiseService.findAll();
  }

  @Post()
  @ApiOperation({ summary: 'Create a new franchise' })
  create(@Body() dto: CreateFranchiseDto) {
    return this.franchiseService.create(dto);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get a franchise by ID' })
  findOne(@Param('id', ParseUUIDPipe) id: string) {
    return this.franchiseService.findOne(id);
  }

  @Put(':id')
  @ApiOperation({ summary: 'Update a franchise' })
  update(@Param('id', ParseUUIDPipe) id: string, @Body() dto: Partial<CreateFranchiseDto>) {
    return this.franchiseService.update(id, dto);
  }

  @Patch(':id/deactivate')
  @ApiOperation({ summary: 'Deactivate a franchise' })
  deactivate(@Param('id', ParseUUIDPipe) id: string) {
    return this.franchiseService.deactivate(id);
  }

  @Get(':id/stats')
  @ApiOperation({ summary: 'Get stats for a franchise' })
  getStats(@Param('id', ParseUUIDPipe) id: string) {
    return this.franchiseService.getStats(id);
  }
}
