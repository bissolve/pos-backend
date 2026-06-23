import {
  WebSocketGateway,
  WebSocketServer,
  SubscribeMessage,
  MessageBody,
  ConnectedSocket,
  OnGatewayConnection,
  OnGatewayDisconnect,
} from '@nestjs/websockets';
import { Server, Socket } from 'socket.io';

@WebSocketGateway({ cors: { origin: '*' }, namespace: '/orders' })
export class OrdersGateway implements OnGatewayConnection, OnGatewayDisconnect {
  @WebSocketServer()
  server!: Server;

  handleConnection(client: Socket): void {
    console.log(`Client connected: ${client.id}`);
  }

  handleDisconnect(client: Socket): void {
    console.log(`Client disconnected: ${client.id}`);
  }

  @SubscribeMessage('joinBranch')
  handleJoinBranch(
    @MessageBody() branchId: string,
    @ConnectedSocket() client: Socket,
  ): { event: string; data: string } {
    client.join(`branch:${branchId}`);
    return { event: 'joined', data: branchId };
  }

  emitNewOrder(branchId: string, order: unknown): void {
    this.server.to(`branch:${branchId}`).emit('newOrder', order);
  }

  emitOrderStatusChanged(branchId: string, orderId: string, status: string): void {
    this.server.to(`branch:${branchId}`).emit('orderStatusChanged', { orderId, status });
  }

  emitTableStatusChanged(branchId: string, tableId: string, status: string): void {
    this.server.to(`branch:${branchId}`).emit('tableStatusChanged', { tableId, status });
  }

  emitInventoryAlert(
    branchId: string,
    itemId: string,
    itemName: string,
    currentStock: number,
  ): void {
    this.server
      .to(`branch:${branchId}`)
      .emit('inventoryAlert', { itemId, itemName, currentStock });
  }
}
