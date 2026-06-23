import {
  Injectable,
  UnauthorizedException,
  ConflictException,
} from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { JwtService } from '@nestjs/jwt';
import { Repository } from 'typeorm';
import * as argon2 from 'argon2';
import { User } from '../../database/entities/user.entity';
import { LoginDto } from './dto/login.dto';
import { RegisterDto } from './dto/register.dto';
import { JwtPayload } from './strategies/jwt.strategy';

export interface AuthTokenResponse {
  accessToken: string;
  user: Omit<User, 'password' | 'pin'>;
}

@Injectable()
export class AuthService {
  constructor(
    @InjectRepository(User)
    private readonly userRepository: Repository<User>,
    private readonly jwtService: JwtService,
  ) {}

  async validateUser(email: string, password: string): Promise<User | null> {
    const user = await this.userRepository
      .createQueryBuilder('user')
      .addSelect('user.password')
      .where('user.email = :email', { email: email.toLowerCase() })
      .andWhere('user.isActive = true')
      .getOne();

    if (!user) {
      return null;
    }

    const isPasswordValid = await argon2.verify(user.password, password);

    if (!isPasswordValid) {
      return null;
    }

    await this.userRepository.update(user.id, { lastLoginAt: new Date() });

    return user;
  }

  async login(loginDto: LoginDto): Promise<AuthTokenResponse> {
    const user = await this.validateUser(loginDto.email, loginDto.password);

    if (!user) {
      throw new UnauthorizedException('Invalid email or password');
    }

    return this.generateToken(user);
  }

  async register(registerDto: RegisterDto): Promise<AuthTokenResponse> {
    const existingUser = await this.userRepository.findOne({
      where: { email: registerDto.email.toLowerCase() },
    });

    if (existingUser) {
      throw new ConflictException('User with this email already exists');
    }

    const hashedPassword = await argon2.hash(registerDto.password);

    const user = this.userRepository.create({
      email: registerDto.email.toLowerCase(),
      password: hashedPassword,
      firstName: registerDto.firstName,
      lastName: registerDto.lastName,
      role: registerDto.role,
      franchiseId: registerDto.franchiseId ?? null,
      branchId: registerDto.branchId ?? null,
    });

    const savedUser = await this.userRepository.save(user);

    return this.generateToken(savedUser);
  }

  async validatePin(userId: string, pin: string): Promise<AuthTokenResponse> {
    const user = await this.userRepository
      .createQueryBuilder('user')
      .addSelect('user.pin')
      .where('user.id = :userId', { userId })
      .andWhere('user.isActive = true')
      .getOne();

    if (!user || !user.pin) {
      throw new UnauthorizedException('User not found or PIN not configured');
    }

    const isPinValid = await argon2.verify(user.pin, pin);

    if (!isPinValid) {
      throw new UnauthorizedException('Invalid PIN');
    }

    await this.userRepository.update(user.id, { lastLoginAt: new Date() });

    return this.generateToken(user);
  }

  private generateToken(user: User): AuthTokenResponse {
    const payload: JwtPayload = {
      sub: user.id,
      email: user.email,
      role: user.role,
      franchiseId: user.franchiseId,
      branchId: user.branchId,
    };

    const { password: _pw, pin: _pin, ...safeUser } = user as User & {
      password?: string;
      pin?: string;
    };

    return {
      accessToken: this.jwtService.sign(payload),
      user: safeUser as Omit<User, 'password' | 'pin'>,
    };
  }
}
