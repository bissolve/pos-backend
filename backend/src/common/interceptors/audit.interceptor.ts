import {
  Injectable,
  NestInterceptor,
  ExecutionContext,
  CallHandler,
  Logger,
} from '@nestjs/common';
import { Observable, tap } from 'rxjs';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Request } from 'express';
import { AuditLog } from '../../database/entities/audit-log.entity';
import { User } from '../../database/entities/user.entity';

const MUTATION_METHODS = new Set(['POST', 'PUT', 'PATCH', 'DELETE']);

@Injectable()
export class AuditInterceptor implements NestInterceptor {
  private readonly logger = new Logger(AuditInterceptor.name);

  constructor(
    @InjectRepository(AuditLog)
    private readonly auditLogRepository: Repository<AuditLog>,
  ) {}

  intercept(context: ExecutionContext, next: CallHandler): Observable<unknown> {
    const request = context
      .switchToHttp()
      .getRequest<Request & { user?: User }>();

    if (!MUTATION_METHODS.has(request.method)) {
      return next.handle();
    }

    const user = request.user;
    const startTime = Date.now();

    return next.handle().pipe(
      tap({
        next: (responseData: unknown) => {
          const duration = Date.now() - startTime;

          const entityType = this.extractEntityType(request.path);
          const entityId = this.extractEntityId(request.path, responseData);

          const log = this.auditLogRepository.create({
            franchiseId: user?.franchiseId ?? null,
            branchId: user?.branchId ?? null,
            userId: user?.id ?? null,
            action: `${request.method}:${request.path}`,
            entityType,
            entityId,
            newValues:
              request.method !== 'DELETE'
                ? (responseData as Record<string, unknown>)
                : null,
            oldValues: null,
            ipAddress:
              (request.headers['x-forwarded-for'] as string)?.split(',')[0]?.trim() ??
              request.socket.remoteAddress ??
              null,
            userAgent: request.headers['user-agent'] ?? null,
          });

          this.auditLogRepository.save(log).catch((err: Error) => {
            this.logger.error(`Failed to save audit log: ${err.message}`);
          });

          this.logger.debug(
            `AUDIT ${request.method} ${request.path} by user:${user?.id ?? 'anonymous'} in ${duration}ms`,
          );
        },
        error: (err: Error) => {
          this.logger.warn(
            `AUDIT ERROR ${request.method} ${request.path}: ${err.message}`,
          );
        },
      }),
    );
  }

  private extractEntityType(path: string): string {
    const segments = path.replace(/^\//, '').split('/');
    return segments[0] ?? 'unknown';
  }

  private extractEntityId(
    path: string,
    responseData: unknown,
  ): string | null {
    const uuidPattern =
      /[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/i;
    const match = path.match(uuidPattern);

    if (match) {
      return match[0];
    }

    if (
      responseData &&
      typeof responseData === 'object' &&
      'id' in responseData &&
      typeof (responseData as Record<string, unknown>)['id'] === 'string'
    ) {
      return (responseData as Record<string, string>)['id'];
    }

    return null;
  }
}
