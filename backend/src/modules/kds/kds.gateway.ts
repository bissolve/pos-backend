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

@WebSocketGateway({ cors: { origin: '*' }, namespace: '/kds' })
export class KdsGateway implements OnGatewayConnection, OnGatewayDisconnect {
  @WebSocketServer()
  server!: Server;

  handleConnection(client: Socket): void {
    console.log(`KDS client connected: ${client.id}`);
  }

  handleDisconnect(client: Socket): void {
    console.log(`KDS client disconnected: ${client.id}`);
  }

  @SubscribeMessage('joinKds')
  handleJoin(
    @MessageBody() branchId: string,
    @ConnectedSocket() client: Socket,
  ): { event: string; data: string } {
    client.join(`kds:${branchId}`);
    return { event: 'joinedKds', data: branchId };
  }

  emitOrderReady(branchId: string, order: unknown): void {
    this.server.to(`kds:${branchId}`).emit('orderReady', order);
  }

  emitOrderUpdated(branchId: string, order: unknown): void {
    this.server.to(`kds:${branchId}`).emit('orderUpdated', order);
  }

  emitNewOrderForKds(branchId: string, order: unknown): void {
    this.server.to(`kds:${branchId}`).emit('newOrder', order);
  }
}
