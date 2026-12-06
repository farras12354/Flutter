import { Router, Request, Response } from 'express';
import { RowDataPacket, ResultSetHeader } from 'mysql2';
import db from '../config/db';

const router = Router();

// GET all users
router.get('/', (req: Request, res: Response) => {
  db.query<RowDataPacket[]>(
    'SELECT id, name, email, phone, address, role, created_at, updated_at FROM users',
    (err, results) => {
      if (err) return res.status(500).json({ message: err.message });
      res.json(results);
    }
  );
});

// GET user by ID
router.get('/:id', (req: Request, res: Response) => {
  db.query<RowDataPacket[]>(
    'SELECT id, name, email, phone, address, role, created_at, updated_at FROM users WHERE id = ?',
    [req.params.id],
    (err, results) => {
      if (err) return res.status(500).json({ message: err.message });
      if (results.length === 0) return res.status(404).json({ message: 'User tidak ditemukan' });
      res.json(results[0]);
    }
  );
});

// POST new user
router.post('/', (req: Request, res: Response) => {
  const name = req.body.name || req.body.nama;
  const { email, password, phone, address, role } = req.body;

  if (!name || !email) {
    return res.status(400).json({ message: 'Nama dan email wajib diisi' });
  }

  const query = `
    INSERT INTO users (name, email, password, phone, address, role)
    VALUES (?, ?, ?, ?, ?, ?)
  `;
  const values = [
    name,
    email,
    password || '123456',
    phone || null,
    address || null,
    role || 'customer',
  ];

  db.query<ResultSetHeader>(query, values, (err, result) => {
    if (err) {
      if ((err as any).code === 'ER_DUP_ENTRY') {
        return res.status(409).json({ message: 'Email sudah terdaftar' });
      }
      return res.status(500).json({ message: err.message });
    }
    res.status(201).json({ message: 'User berhasil ditambahkan', id: result.insertId });
  });
});

// PUT update user
router.put('/:id', (req: Request, res: Response) => {
  const name = req.body.name || req.body.nama;
  const { email, phone, address, role } = req.body;

  if (!name || !email) {
    return res.status(400).json({ message: 'Nama dan email wajib diisi' });
  }

  const query = `
    UPDATE users 
    SET name = ?, email = ?, phone = ?, address = ?, role = ?
    WHERE id = ?
  `;
  const values = [name, email, phone || null, address || null, role || 'customer', req.params.id];

  db.query<ResultSetHeader>(query, values, (err, result) => {
    if (err) {
      if ((err as any).code === 'ER_DUP_ENTRY') {
        return res.status(409).json({ message: 'Email sudah terdaftar' });
      }
      return res.status(500).json({ message: err.message });
    }
    if (result.affectedRows === 0) return res.status(404).json({ message: 'User tidak ditemukan' });
    res.json({ message: 'Data user berhasil diupdate' });
  });
});

// DELETE user
router.delete('/:id', (req: Request, res: Response) => {
  db.query<ResultSetHeader>('DELETE FROM users WHERE id = ?', [req.params.id], (err, result) => {
    if (err) return res.status(500).json({ message: err.message });
    if (result.affectedRows === 0) return res.status(404).json({ message: 'User tidak ditemukan' });
    res.json({ message: 'Data user berhasil dihapus' });
  });
});

export default router;
