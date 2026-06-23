import { Injectable } from '@nestjs/common';
import * as crypto from 'crypto';
import { Order } from '../../database/entities/order.entity';
import { OrdersService } from '../orders/orders.service';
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

interface TalabatOrderPayload {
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
  constructor(private readonly ordersService: OrdersService) {}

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

    return this.ordersService.create(
      payload.branchId,
      payload.franchiseId ?? '',
      'webhook',
      dto,
    );
  }

  async processTalabatOrder(payload: TalabatOrderPayload): Promise<Order> {
    const dto: CreateOrderDto = {
      channel: OrderChannel.TALABAT,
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

    return this.ordersService.create(
      payload.branchId,
      payload.franchiseId ?? '',
      'webhook',
      dto,
    );
  }

  verifyTalabatSignature(
    payload: string,
    signature: string,
    secret: string,
  ): boolean {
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
