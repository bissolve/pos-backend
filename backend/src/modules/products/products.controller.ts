import {
  Controller,
  Get,
  Post,
  Put,
  Delete,
  Patch,
  Param,
  Body,
  Query,
  UseGuards,
  ParseUUIDPipe,
  HttpCode,
  HttpStatus,
} from '@nestjs/common';
import {
  ApiTags,
  ApiBearerAuth,
  ApiOperation,
  ApiQuery,
  ApiProperty,
} from '@nestjs/swagger';
import { IsBoolean } from 'class-validator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { ProductsService } from './products.service';
import { CreateCategoryDto } from './dto/create-category.dto';
import { CreateProductDto } from './dto/create-product.dto';
import { CurrentUser } from '../auth/decorators/current-user.decorator';

class ToggleAvailabilityDto {
  @ApiProperty({ example: true })
  @IsBoolean()
  available!: boolean;
}

@ApiTags('Products')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('products')
export class ProductsController {
  constructor(private readonly productsService: ProductsService) {}

  // ─── Categories ─────────────────────────────────────────────────────────────

  @Get('categories')
  @ApiOperation({ summary: 'List all categories' })
  @ApiQuery({ name: 'branchId', required: false })
  getCategories(
    @CurrentUser() user: { branchId: string; franchiseId: string },
    @Query('branchId') branchId?: string,
  ) {
    return this.productsService.getCategories(
      branchId ?? user.branchId,
      user.franchiseId,
    );
  }

  @Post('categories')
  @ApiOperation({ summary: 'Create a category' })
  @HttpCode(HttpStatus.CREATED)
  createCategory(
    @Body() dto: CreateCategoryDto,
    @CurrentUser() user: { branchId: string; franchiseId: string },
  ) {
    return this.productsService.createCategory(user.franchiseId, user.branchId, dto);
  }

  @Put('categories/:id')
  @ApiOperation({ summary: 'Update a category' })
  updateCategory(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: CreateCategoryDto,
    @CurrentUser() user: { branchId: string },
  ) {
    return this.productsService.updateCategory(id, user.branchId, dto);
  }

  @Delete('categories/:id')
  @ApiOperation({ summary: 'Delete a category' })
  @HttpCode(HttpStatus.NO_CONTENT)
  deleteCategory(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: { branchId: string },
  ) {
    return this.productsService.deleteCategory(id, user.branchId);
  }

  // ─── Products ────────────────────────────────────────────────────────────────

  @Get()
  @ApiOperation({ summary: 'List products' })
  @ApiQuery({ name: 'branchId', required: false })
  @ApiQuery({ name: 'categoryId', required: false })
  @ApiQuery({ name: 'available', required: false, type: Boolean })
  getProducts(
    @CurrentUser() user: { branchId: string },
    @Query('branchId') branchId?: string,
    @Query('categoryId') categoryId?: string,
    @Query('available') available?: string,
  ) {
    const bid = branchId ?? user.branchId;
    if (available === 'false') {
      return this.productsService.getAllProducts(bid);
    }
    return this.productsService.getProducts(bid, categoryId);
  }

  @Post()
  @ApiOperation({ summary: 'Create a product' })
  @HttpCode(HttpStatus.CREATED)
  createProduct(
    @Body() dto: CreateProductDto,
    @CurrentUser() user: { branchId: string; franchiseId: string },
  ) {
    return this.productsService.createProduct(user.franchiseId, user.branchId, dto);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get product by ID (with modifiers)' })
  getProductById(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: { branchId: string },
  ) {
    return this.productsService.getProductById(id, user.branchId);
  }

  @Put(':id')
  @ApiOperation({ summary: 'Update a product' })
  updateProduct(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: CreateProductDto,
    @CurrentUser() user: { branchId: string },
  ) {
    return this.productsService.updateProduct(id, user.branchId, dto);
  }

  @Patch(':id/availability')
  @ApiOperation({ summary: 'Toggle product availability' })
  toggleAvailability(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() body: ToggleAvailabilityDto,
    @CurrentUser() user: { branchId: string },
  ) {
    return this.productsService.toggleAvailability(id, user.branchId, body.available);
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Delete a product' })
  @HttpCode(HttpStatus.NO_CONTENT)
  deleteProduct(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: { branchId: string },
  ) {
    return this.productsService.deleteProduct(id, user.branchId);
  }
}
