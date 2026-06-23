import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, IsNull } from 'typeorm';
import { Notification } from '../../database/entities/notification.entity';

@Injectable()
export class NotificationsService {
  constructor(
    @InjectRepository(Notification)
    private readonly notificationRepo: Repository<Notification>,
  ) {}

  async create(
    franchiseId: string,
    branchId: string | null,
    type: string,
    title: string,
    body: string,
    data?: Record<string, unknown>,
    targetRole?: string,
  ): Promise<Notification> {
    const notification = this.notificationRepo.create({
      franchiseId,
      branchId: branchId ?? null,
      type,
      title,
      body,
      data: data ?? null,
      targetRole: targetRole ?? null,
      isRead: false,
    });
    return this.notificationRepo.save(notification);
  }

  async findAll(branchId: string, targetRole?: string): Promise<Notification[]> {
    const qb = this.notificationRepo
      .createQueryBuilder('notification')
      .where('notification.branchId = :branchId', { branchId })
      .andWhere('notification.deletedAt IS NULL')
      .orderBy('notification.isRead', 'ASC')
      .addOrderBy('notification.createdAt', 'DESC');

    if (targetRole) {
      qb.andWhere(
        '(notification.targetRole = :targetRole OR notification.targetRole IS NULL)',
        { targetRole },
      );
    }

    return qb.getMany();
  }

  async markRead(id: string): Promise<Notification> {
    const notification = await this.notificationRepo.findOne({
      where: { id, deletedAt: IsNull() },
    });
    if (!notification) throw new NotFoundException(`Notification ${id} not found`);
    notification.isRead = true;
    return this.notificationRepo.save(notification);
  }

  async markAllRead(branchId: string): Promise<{ updated: number }> {
    const result = await this.notificationRepo
      .createQueryBuilder()
      .update(Notification)
      .set({ isRead: true })
      .where('branchId = :branchId', { branchId })
      .andWhere('isRead = false')
      .andWhere('deletedAt IS NULL')
      .execute();

    return { updated: result.affected ?? 0 };
  }
}
