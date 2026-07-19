import {
  Controller,
  Post,
  UseGuards,
  UseInterceptors,
  UploadedFile,
  BadRequestException,
  HttpCode,
  HttpStatus,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { ApiTags, ApiBearerAuth, ApiOperation, ApiConsumes } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { BillScanService, ParseBillResult } from './bill-scan.service';

const MAX_FILE_BYTES = 15 * 1024 * 1024;

@ApiTags('Bill Scan')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('bill-scan')
export class BillScanController {
  constructor(private readonly billScanService: BillScanService) {}

  @Post('parse')
  @ApiOperation({
    summary:
      'Upload a photo of a supplier bill/receipt and get back candidate inventory line items',
  })
  @ApiConsumes('multipart/form-data')
  @HttpCode(HttpStatus.OK)
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: MAX_FILE_BYTES } }))
  async parse(
    @UploadedFile() file: Express.Multer.File,
  ): Promise<ParseBillResult> {
    if (!file) {
      throw new BadRequestException('No file uploaded');
    }
    if (!file.mimetype?.startsWith('image/')) {
      throw new BadRequestException('File must be an image');
    }
    return this.billScanService.parseBill(file);
  }
}
