import {
  Controller,
  Get,
  Post,
  Put,
  Patch,
  Param,
  Body,
  Query,
  UseGuards,
  ParseUUIDPipe,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth, ApiQuery } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { BranchService } from './branch.service';
import { CreateBranchDto } from './dto/create-branch.dto';

@ApiTags('Branches')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('branches')
export class BranchController {
  constructor(private readonly branchService: BranchService) {}

  @Get()
  @ApiOperation({ summary: 'List branches for a franchise' })
  @ApiQuery({ name: 'franchiseId', required: true, type: String })
  findAll(@Query('franchiseId') franchiseId: string) {
    return this.branchService.findAll(franchiseId);
  }

  @Post()
  @ApiOperation({ summary: 'Create a new branch' })
  create(@Body() dto: CreateBranchDto) {
    return this.branchService.create(dto);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get a branch by ID' })
  findOne(@Param('id', ParseUUIDPipe) id: string) {
    return this.branchService.findOne(id);
  }

  @Put(':id')
  @ApiOperation({ summary: 'Update a branch' })
  update(@Param('id', ParseUUIDPipe) id: string, @Body() dto: Partial<CreateBranchDto>) {
    return this.branchService.update(id, dto);
  }

  @Patch(':id/deactivate')
  @ApiOperation({ summary: 'Deactivate a branch' })
  deactivate(@Param('id', ParseUUIDPipe) id: string) {
    return this.branchService.deactivate(id);
  }

  @Get(':id/stats')
  @ApiOperation({ summary: 'Get stats for a branch' })
  getStats(@Param('id', ParseUUIDPipe) id: string) {
    return this.branchService.getBranchStats(id);
  }
}
