import { Injectable } from '@nestjs/common';
import * as crypto from 'crypto';
import { Order } from '../../database/entities/order.entity';
import { OrdersService } from '../orders/orders.service';
import { BranchService } from '../branch/branch.service';
import {
  CreateOrderDto,
  OrderChannel,
  OrderType,
} from '../orders/dto/create-order.dto';

interface PosWebhookPayload {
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

// Shared shape for delivery-aggregator (Talabat/Noon) order webhooks — both
// platforms push a similar order structure; adjust per-field mapping here
// once each platform's real webhook payload documentation is available.
interface AggregatorOrderPayload {
  externalOrderId?: string;
  branchId: string;
  franchiseId?: string;
  customerName?: string;
  customerPhone?: string;
  notes?: string;
  deliveryFee?: number;
  items: Array<{
    name: string;
    unitPrice: number;
    quantity: number;
    notes?: string;
  }>;
}

@Injectable()
export class WebhookService {
  constructor(
    private readonly ordersService: OrdersService,
    private readonly branchService: BranchService,
  ) {}

  /** Aggregator webhooks (Talabat/Noon) are scoped per branch/store and
   * typically won't know our internal franchiseId — resolve it from the
   * branch rather than accepting a caller-supplied value, and rather than
   * silently inserting an empty string (which fails: franchiseId is a UUID
   * column, and '' is not a valid UUID even though the column is nullable). */
  private async resolveFranchiseId(branchId: string, provided?: string): Promise<string> {
    if (provided) return provided;
    const branch = await this.branchService.findOne(branchId);
    return branch.franchiseId;
  }

  async processIncomingOrder(payload: PosWebhookPayload): Promise<Order> {
    const channelMap: Record<string, OrderChannel> = {
      talabat: OrderChannel.TALABAT,
      zomato: OrderChannel.ZOMATO,
      uber_eats: OrderChannel.UBER_EATS,
      deliveroo: OrderChannel.DELIVEROO,
      noon_food: OrderChannel.NOON_FOOD,
      car_delivery: OrderChannel.CAR_DELIVERY,
      phone: OrderChannel.PHONE,
      webhook: OrderChannel.WEBHOOK,
      in_house: OrderChannel.IN_HOUSE,
    };

    const channel: OrderChannel =
      (payload.channel ? channelMap[payload.channel] : undefined) ?? OrderChannel.WEBHOOK;

    const dto: CreateOrderDto = {
      channel,
      type: OrderType.DELIVERY,
      customerName: payload.customer_name,
      customerPhone: payload.customer_phone,
      notes: payload.notes,
      items: payload.items.map((item) => ({
        name: item.name,
        unitPrice: item.price,
        quantity: item.quantity,
        notes: item.notes,
        vatRate: 0.05,
      })),
    };

    const franchiseId = await this.resolveFranchiseId(payload.branchId, payload.franchiseId);
    // No authenticated user for webhook-originated orders — audit_logs.userId
    // is a nullable UUID column, so this must be null, not a placeholder
    // string (which previously broke the insert: 'webhook' is not a UUID).
    return this.ordersService.create(payload.branchId, franchiseId, null, dto);
  }

  async processTalabatOrder(payload: AggregatorOrderPayload): Promise<Order> {
    return this.processAggregatorOrder(OrderChannel.TALABAT, payload);
  }

  async processNoonOrder(payload: AggregatorOrderPayload): Promise<Order> {
    return this.processAggregatorOrder(OrderChannel.NOON_FOOD, payload);
  }

  private async processAggregatorOrder(
    channel: OrderChannel,
    payload: AggregatorOrderPayload,
  ): Promise<Order> {
    const dto: CreateOrderDto = {
      channel,
      type: OrderType.DELIVERY,
      customerName: payload.customerName,
      customerPhone: payload.customerPhone,
      notes: payload.notes,
      deliveryFee: payload.deliveryFee ?? 0,
      externalOrderId: payload.externalOrderId,
      items: payload.items.map((item) => ({
        name: item.name,
        unitPrice: item.unitPrice,
        quantity: item.quantity,
        notes: item.notes,
        vatRate: 0.05,
      })),
    };

    const franchiseId = await this.resolveFranchiseId(payload.branchId, payload.franchiseId);
    // No authenticated user for webhook-originated orders — audit_logs.userId
    // is a nullable UUID column, so this must be null, not a placeholder
    // string (which previously broke the insert: 'webhook' is not a UUID).
    return this.ordersService.create(payload.branchId, franchiseId, null, dto);
  }

  /** Generic HMAC-SHA256 signature check shared by every aggregator webhook
   * (Talabat, Noon, ...) — each platform signs its raw request body the same
   * way, just with its own header name and secret. */
  verifyHmacSignature(payload: string, signature: string, secret: string): boolean {
    try {
      const hmac = crypto.createHmac('sha256', secret);
      hmac.update(payload);
      const expected = hmac.digest('hex');
      return crypto.timingSafeEqual(
        Buffer.from(signature, 'hex'),
        Buffer.from(expected, 'hex'),
      );
    } catch {
      return false;
    }
  }
}
