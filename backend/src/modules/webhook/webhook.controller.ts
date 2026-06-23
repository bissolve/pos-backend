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
    const secret = this.configService.get<string>('TALABAT_WEBHOOK_SECRET', '');

    if (secret) {
      const rawBody = req.rawBody?.toString() ?? JSON.stringify(body);
      const isValid = this.webhookService.verifyTalabatSignature(
        rawBody,
        signature ?? '',
        secret,
      );
      if (!isValid) {
        throw new UnauthorizedException('Invalid Talabat signature');
      }
    }

    const payload = {
      branchId: body.branchId as string,
      franchiseId: body.franchiseId as string | undefined,
      externalOrderId: body.orderId as string | undefined,
      customerName: body.customerName as string | undefined,
      customerPhone: body.customerPhone as string | undefined,
      notes: body.notes as string | undefined,
      deliveryFee: body.deliveryFee as number | undefined,
      items: (body.items as Array<{
        name: string;
        unitPrice: number;
        quantity: number;
        notes?: string;
      }>) ?? [],
    };

    const order = await this.webhookService.processTalabatOrder(payload);
    return { status: 'created', orderId: order.id };
  }

  @Get('health')
  @ApiOperation({ summary: 'Webhook endpoint health check' })
  health() {
    return { status: 'ok', timestamp: new Date().toISOString() };
  }
}
