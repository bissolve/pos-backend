import {
  Controller,
  Get,
  Patch,
  Param,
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
} from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { NotificationsService } from './notifications.service';
import { CurrentUser } from '../auth/decorators/current-user.decorator';

@ApiTags('Notifications')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('notifications')
export class NotificationsController {
  constructor(private readonly notificationsService: NotificationsService) {}

  @Get()
  @ApiOperation({ summary: 'List notifications' })
  @ApiQuery({ name: 'branchId', required: false })
  @ApiQuery({ name: 'role', required: false })
  findAll(
    @CurrentUser() user: { branchId: string },
    @Query('branchId') branchId?: string,
    @Query('role') role?: string,
  ) {
    return this.notificationsService.findAll(branchId ?? user.branchId, role);
  }

  @Patch(':id/read')
  @ApiOperation({ summary: 'Mark a notification as read' })
  markRead(@Param('id', ParseUUIDPipe) id: string) {
    return this.notificationsService.markRead(id);
  }

  @Patch('read-all')
  @ApiOperation({ summary: 'Mark all notifications as read for a branch' })
  @ApiQuery({ name: 'branchId', required: false })
  @HttpCode(HttpStatus.OK)
  markAllRead(
    @CurrentUser() user: { branchId: string },
    @Query('branchId') branchId?: string,
  ) {
    return this.notificationsService.markAllRead(branchId ?? user.branchId);
  }
}
