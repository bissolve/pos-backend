import { HttpException, HttpStatus, Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import axios from 'axios';
import * as FormData from 'form-data';

export interface ParsedLineItem {
  name: string;
  quantity: number;
  unitPrice: number | null;
  confidence: number | null;
}

export interface ParseBillResult {
  rawText: string;
  items: ParsedLineItem[];
}

@Injectable()
export class BillScanService {
  private readonly logger = new Logger(BillScanService.name);

  constructor(private readonly configService: ConfigService) {}

  async parseBill(file: Express.Multer.File): Promise<ParseBillResult> {
    const baseUrl = this.configService.get<string>(
      'OCR_SERVICE_URL',
      'http://localhost:8000',
    );

    const form = new FormData();
    form.append('file', file.buffer, {
      filename: file.originalname || 'bill.jpg',
      contentType: file.mimetype,
    });

    try {
      const response = await axios.post<ParseBillResult>(`${baseUrl}/parse`, form, {
        headers: form.getHeaders(),
        timeout: 30_000,
        maxContentLength: 20 * 1024 * 1024,
      });
      return response.data;
    } catch (err) {
      this.logger.error(
        `OCR service request failed: ${err instanceof Error ? err.message : String(err)}`,
      );
      throw new HttpException(
        'Could not process bill image — OCR service unavailable',
        HttpStatus.BAD_GATEWAY,
      );
    }
  }
}
