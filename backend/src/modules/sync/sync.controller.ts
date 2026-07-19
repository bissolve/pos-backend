import {
  Controller,
  Post,
  Get,
  Body,
  Query,
  UseGuards,
  HttpCode,
  HttpStatus,
} from '@nestjs/common';
import {
  ApiTags,
  ApiBearerAuth,
  ApiOperation,
  ApiQuery,
} from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { SyncService } from './sync.service';
import { SyncPayloadDto } from './dto/sync-payload.dto';
import { CurrentUser } from '../auth/decorators/current-user.decorator';

@ApiTags('Sync')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('sync')
export class SyncController {
  constructor(private readonly syncService: SyncService) {}

  @Post('push')
  @ApiOperation({ summary: 'Push offline-created orders to server' })
  @HttpCode(HttpStatus.OK)
  pushChanges(
    @Body() payload: SyncPayloadDto,
    @CurrentUser() user: { branchId: string; franchiseId: string; id: string },
  ) {
    return this.syncService.pushChanges(
      payload.branchId || user.branchId,
      payload.franchiseId || user.franchiseId,
      user.id,
      payload,
    );
  }

  @Get('pull')
  @ApiOperation({ summary: 'Pull server changes since a given timestamp' })
  @ApiQuery({ name: 'branchId', required: false })
  @ApiQuery({ name: 'since', required: true, description: 'ISO timestamp' })
  pullChanges(
    @CurrentUser() user: { branchId: string },
    @Query('since') since: string,
    @Query('branchId') branchId?: string,
  ) {
    return this.syncService.pullChanges(branchId ?? user.branchId, since);
  }
}
