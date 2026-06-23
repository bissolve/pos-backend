import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Franchise } from '../../database/entities/franchise.entity';
import { CreateFranchiseDto } from './dto/create-franchise.dto';

@Injectable()
export class FranchiseService {
  constructor(
    @InjectRepository(Franchise)
    private readonly franchiseRepository: Repository<Franchise>,
  ) {}

  async findAll(): Promise<Franchise[]> {
    return this.franchiseRepository.find({ where: { isActive: true } });
  }

  async findOne(id: string): Promise<Franchise> {
    const franchise = await this.franchiseRepository.findOne({ where: { id } });
    if (!franchise) {
      throw new NotFoundException(`Franchise with id ${id} not found`);
    }
    return franchise;
  }

  async create(dto: CreateFranchiseDto): Promise<Franchise> {
    const franchise = this.franchiseRepository.create(dto);
    return this.franchiseRepository.save(franchise);
  }

  async update(id: string, dto: Partial<CreateFranchiseDto>): Promise<Franchise> {
    await this.findOne(id);
    await this.franchiseRepository.update(id, dto);
    return this.findOne(id);
  }

  async deactivate(id: string): Promise<{ message: string }> {
    await this.findOne(id);
    await this.franchiseRepository.update(id, { isActive: false });
    return { message: `Franchise ${id} deactivated` };
  }

  async getStats(id: string): Promise<{ branchCount: number; totalOrders: number; totalRevenue: number }> {
    await this.findOne(id);
    const branchCount = await this.franchiseRepository
      .createQueryBuilder('franchise')
      .leftJoin('franchise.branches', 'branch')
      .where('franchise.id = :id', { id })
      .select('COUNT(branch.id)', 'count')
      .getRawOne()
      .then((r) => parseInt(r?.count ?? '0', 10));

    return {
      branchCount,
      totalOrders: 0,
      totalRevenue: 0,
    };
  }
}
