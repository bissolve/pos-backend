import {
  Controller,
  Post,
  Get,
  Body,
  Headers,
  RawBodyRequest,
  Req,
  UnauthorizedException,
  HttpCode,
  HttpStatus,
  Logger,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { ApiTags, ApiOperation } from '@nestjs/swagger';
import { Request } from 'express';
import { WebhookService } from './webhook.service';

interface PosWebhookBody {
  channel?: string;
  branchId: string;
  franchiseId?: string;
  customer_name?: string;
  customer_phone?: string;
  notes?: string;
  items: Array<{
    name: string;
    price: number;
    quantity: number;
    notes?: string;
  }>;
}

@ApiTags('Webhooks')
@Controller('webhooks')
export class WebhookController {
  private readonly logger = new Logger(WebhookController.name);

  constructor(
    private readonly webhookService: WebhookService,
    private readonly configService: ConfigService,
  ) {}

  @Post('pos')
  @ApiOperation({ summary: 'Generic POS webhook (Flutter app / n8n / Zapier)' })
  @HttpCode(HttpStatus.CREATED)
  async posWebhook(@Body() body: PosWebhookBody) {
    const order = await this.webhookService.processIncomingOrder(body);
    return { status: 'created', orderId: order.id };
  }

  @Post('talabat')
  @ApiOperation({ summary: 'Talabat webhook with HMAC-SHA256 signature verification' })
  @HttpCode(HttpStatus.CREATED)
  async talabatWebhook(
    @Req() req: RawBodyRequest<Request>,
    @Headers('x-talabat-signature') signature: string,
    @Body() body: Record<string, unknown>,
  ) {
    this.verifySignature(req, signature, 'TALABAT_WEBHOOK_SECRET', 'Talabat');
    const order = await this.webhookService.processTalabatOrder(
      this.mapAggregatorBody(body),
    );
    return { status: 'created', orderId: order.id };
  }

  @Post('noon')
  @ApiOperation({ summary: 'Noon Food webhook with HMAC-SHA256 signature verification' })
  @HttpCode(HttpStatus.CREATED)
  async noonWebhook(
    @Req() req: RawBodyRequest<Request>,
    @Headers('x-noon-signature') signature: string,
    @Body() body: Record<string, unknown>,
  ) {
    this.verifySignature(req, signature, 'NOON_WEBHOOK_SECRET', 'Noon');
    const order = await this.webhookService.processNoonOrder(
      this.mapAggregatorBody(body),
    );
    return { status: 'created', orderId: order.id };
  }

  @Get('health')
  @ApiOperation({ summary: 'Webhook endpoint health check' })
  health() {
    return { status: 'ok', timestamp: new Date().toISOString() };
  }

  /** Verifies `x-{platform}-signature` against the raw request body when a
   * secret is configured for that platform. Skipped (with a warning) when no
   * secret is set, so local/dev setups without real aggregator credentials
   * keep working — set the env var in production to enforce verification. */
  private verifySignature(
    req: RawBodyRequest<Request>,
    signature: string | undefined,
    secretEnvKey: string,
    platformName: string,
  ): void {
    const secret = this.configService.get<string>(secretEnvKey, '');
    if (!secret) {
      this.logger.warn(
        `${secretEnvKey} is not set — skipping ${platformName} signature verification`,
      );
      return;
    }
    if (!req.rawBody) {
      throw new UnauthorizedException(
        `Cannot verify ${platformName} signature: raw request body unavailable`,
      );
    }
    const isValid = this.webhookService.verifyHmacSignature(
      req.rawBody.toString('utf8'),
      signature ?? '',
      secret,
    );
    if (!isValid) {
      throw new UnauthorizedException(`Invalid ${platformName} signature`);
    }
  }

  private mapAggregatorBody(body: Record<string, unknown>) {
    return {
      branchId: body.branchId as string,
      franchiseId: body.franchiseId as string | undefined,
      externalOrderId: body.orderId as string | undefined,
      customerName: body.customerName as string | undefined,
      customerPhone: body.customerPhone as string | undefined,
      notes: body.notes as string | undefined,
      deliveryFee: body.deliveryFee as number | undefined,
      items:
        (body.items as Array<{
          name: string;
          unitPrice: number;
          quantity: number;
          notes?: string;
        }>) ?? [],
    };
  }
}
