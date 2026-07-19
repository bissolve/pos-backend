import { Module } from '@nestjs/common';
import { BillScanController } from './bill-scan.controller';
import { BillScanService } from './bill-scan.service';

@Module({
  controllers: [BillScanController],
  providers: [BillScanService],
})
export class BillScanModule {}
