import { Router, Request, Response } from 'express';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { RowDataPacket, ResultSetHeader } from 'mysql2';
import db from '../config/db';
import { verifyToken, AuthRequest } from '../middleware/auth';
import { upload } from '../middleware/upload';

const router = Router();
const JWT_SECRET = process.env.JWT_SECRET || 'rentcar_super_secret_jwt_key_2026';

// POST /register - Registrasi User Baru (langsung menghasilkan Token JWT, mendukung JSON & form-data)
router.post('/register', upload.none(), async (req: Request, res: Response) => {
  const body = req.body || {};
  const { name, nama, email, password, phone, address, role } = body;
  const userName = name || nama;

  if (!userName || !email || !password) {
    return res.status(400).json({
      message: 'Name, email, dan password wajib diisi',
    });
  }

  try {
    // Hash password dengan bcrypt
    const hashedPassword = await bcrypt.hash(password, 10);
    const userRole = role || 'customer';

    const query = `
      INSERT INTO users (name, email, password, phone, address, role)
      VALUES (?, ?, ?, ?, ?, ?)
    `;
    const values = [userName, email, hashedPassword, phone || null, address || null, userRole];

    db.query<ResultSetHeader>(query, values, (err, result) => {
      if (err) {
        if ((err as any).code === 'ER_DUP_ENTRY') {
          return res.status(409).json({ message: 'Email sudah terdaftar' });
        }
        return res.status(500).json({ message: err.message });
      }

      // Generate JWT Token langsung saat register
      const payload = {
        id: result.insertId,
        email,
        role: userRole,
      };

      const token = jwt.sign(payload, JWT_SECRET, {
        expiresIn: '24h',
      });

      res.status(201).json({
        message: 'Registrasi berhasil',
        token,
        user: {
          id: result.insertId,
          name: userName,
          email,
          role: userRole,
          phone: phone || null,
          address: address || null,
        },
      });
    });
  } catch (error: any) {
    res.status(500).json({ message: error.message });
  }
});

// POST /login - Login & Dapatkan Token JWT (mendukung JSON & form-data)
router.post('/login', upload.none(), (req: Request, res: Response) => {
  const body = req.body || {};
  const { email, password } = body;

  if (!email || !password) {
    return res.status(400).json({ message: 'Email dan password wajib diisi' });
  }

  const query = 'SELECT * FROM users WHERE email = ? LIMIT 1';
  db.query<RowDataPacket[]>(query, [email], async (err, results) => {
    if (err) return res.status(500).json({ message: err.message });
    if (results.length === 0) {
      return res.status(401).json({ message: 'Email atau password salah' });
    }

    const user = results[0];

    // Cek kecocokan password (bcrypt atau fallback plain text jika data seeder lama)
    let isMatch = false;
    try {
      isMatch = await bcrypt.compare(password, user.password);
    } catch {
      isMatch = false;
    }

    if (!isMatch && user.password === password) {
      isMatch = true;
    }

    if (!isMatch) {
      return res.status(401).json({ message: 'Email atau password salah' });
    }

    // Generate JWT Token
    const payload = {
      id: user.id,
      email: user.email,
      role: user.role,
    };

    const token = jwt.sign(payload, JWT_SECRET, {
      expiresIn: '24h',
    });

    res.json({
      message: 'Login berhasil',
      token,
      user: {
        id: user.id,
        name: user.name,
        email: user.email,
        role: user.role,
        phone: user.phone,
        address: user.address,
      },
    });
  });
});

// GET /me - Cek Profile User yang Sedang Login (Protected by JWT)
router.get('/me', verifyToken, (req: AuthRequest, res: Response) => {
  const userId = req.user?.id;

  const query = `
    SELECT id, name, email, phone, address, role, created_at, updated_at 
    FROM users 
    WHERE id = ?
  `;
  db.query<RowDataPacket[]>(query, [userId], (err, results) => {
    if (err) return res.status(500).json({ message: err.message });
    if (results.length === 0) {
      return res.status(404).json({ message: 'User tidak ditemukan' });
    }
    res.json({
      message: 'Data profile user berhasil diambil',
      user: results[0],
    });
  });
});

export default router;
