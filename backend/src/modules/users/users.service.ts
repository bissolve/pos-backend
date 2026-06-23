import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import * as argon2 from 'argon2';
import { User } from '../../database/entities/user.entity';
import { CreateUserDto } from './dto/create-user.dto';
import { UpdateUserDto } from './dto/update-user.dto';

type SafeUser = Omit<User, 'password' | 'pin'>;

@Injectable()
export class UsersService {
  constructor(
    @InjectRepository(User)
    private readonly userRepository: Repository<User>,
  ) {}

  async findAll(franchiseId: string, branchId?: string): Promise<SafeUser[]> {
    const where: Record<string, string> = { franchiseId };
    if (branchId) {
      where.branchId = branchId;
    }
    return this.userRepository.find({ where, select: this.safeSelect() }) as Promise<SafeUser[]>;
  }

  async findOne(id: string, franchiseId?: string): Promise<SafeUser> {
    const where: Record<string, string> = { id };
    if (franchiseId) {
      where.franchiseId = franchiseId;
    }
    const user = await this.userRepository.findOne({ where, select: this.safeSelect() });
    if (!user) {
      throw new NotFoundException(`User with id ${id} not found`);
    }
    return user as SafeUser;
  }

  async findByEmail(email: string): Promise<User | null> {
    return this.userRepository
      .createQueryBuilder('user')
      .addSelect('user.password')
      .where('user.email = :email', { email })
      .getOne();
  }

  async create(dto: CreateUserDto): Promise<SafeUser> {
    const hashedPassword = await argon2.hash(dto.password);
    const user = this.userRepository.create({
      ...dto,
      password: hashedPassword,
    });
    const saved = await this.userRepository.save(user);
    const { password: _p, pin: _pin, ...safeUser } = saved;
    return safeUser as SafeUser;
  }

  async update(id: string, dto: UpdateUserDto): Promise<SafeUser> {
    const user = await this.userRepository.findOne({ where: { id } });
    if (!user) throw new NotFoundException(`User with id ${id} not found`);
    const dtoWithPw = dto as UpdateUserDto & { password?: string };
    if (dtoWithPw.password) {
      dtoWithPw.password = await argon2.hash(dtoWithPw.password);
    }
    Object.assign(user, dto);
    await this.userRepository.save(user);
    return this.findOne(id);
  }

  async deactivate(id: string): Promise<{ message: string }> {
    await this.findOne(id);
    await this.userRepository.update(id, { isActive: false });
    return { message: `User ${id} deactivated` };
  }

  async setPin(id: string, pin: string): Promise<{ message: string }> {
    await this.findOne(id);
    const hashedPin = await argon2.hash(pin);
    await this.userRepository.update(id, { pin: hashedPin });
    return { message: 'PIN updated successfully' };
  }

  private safeSelect(): (keyof User)[] {
    return [
      'id',
      'franchiseId',
      'branchId',
      'email',
      'firstName',
      'lastName',
      'role',
      'isActive',
      'lastLoginAt',
      'createdAt',
      'updatedAt',
      'deletedAt',
    ];
  }
}
