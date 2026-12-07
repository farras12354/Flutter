import { Router, Request, Response } from 'express';
import { RowDataPacket, ResultSetHeader } from 'mysql2';
import db from '../config/db';
import { verifyToken } from '../middleware/auth';

const router = Router();

// Semua endpoint bookings wajib login (Bearer token)
router.use(verifyToken);

// GET all bookings
router.get('/', (req: Request, res: Response) => {
  const query = `
    SELECT 
      b.*, 
      u.name AS customer_name, 
      u.phone AS customer_phone,
      c.brand, 
      c.model, 
      c.license_plate,
      c.price_per_day,
      c.image
    FROM bookings b
    LEFT JOIN users u ON b.customer_id = u.id
    LEFT JOIN cars c ON b.car_id = c.id
    ORDER BY b.id DESC
  `;
  db.query<RowDataPacket[]>(query, (err, results) => {
    if (err) return res.status(500).json({ message: err.message });
    res.json(results);
  });
});

// GET booking by ID
router.get('/:id', (req: Request, res: Response) => {
  const query = `
    SELECT 
      b.*, 
      u.name AS customer_name, 
      u.phone AS customer_phone,
      c.brand, 
      c.model, 
      c.license_plate
    FROM bookings b
    LEFT JOIN users u ON b.customer_id = u.id
    LEFT JOIN cars c ON b.car_id = c.id
    WHERE b.id = ?
  `;
  db.query<RowDataPacket[]>(query, [req.params.id], (err, results) => {
    if (err) return res.status(500).json({ message: err.message });
    if (results.length === 0) return res.status(404).json({ message: 'Booking tidak ditemukan' });
    res.json(results[0]);
  });
});

// POST create booking
router.post('/', (req: Request, res: Response) => {
  const { car_id, customer_id, start_date, end_date, delivery_address, total_price, notes } = req.body;

  if (!car_id || !start_date || !end_date || !delivery_address) {
    return res.status(400).json({ message: 'car_id, start_date, end_date, dan delivery_address wajib diisi' });
  }

  const query = `
    INSERT INTO bookings (car_id, customer_id, start_date, end_date, delivery_address, total_price, status)
    VALUES (?, ?, ?, ?, ?, ?, 'pending')
  `;
  const values = [
    car_id,
    customer_id || 1,
    start_date,
    end_date,
    delivery_address,
    total_price || 0,
  ];

  db.query<ResultSetHeader>(query, values, (err, result) => {
    if (err) return res.status(500).json({ message: err.message });
    res.status(201).json({
      message: 'Booking berhasil dibuat',
      booking_id: result.insertId,
    });
  });
});

// PUT update booking status (approve/reject)
router.put('/:id/status', (req: Request, res: Response) => {
  const { status } = req.body;
  if (!['pending', 'approved', 'rejected', 'completed'].includes(status)) {
    return res.status(400).json({ message: 'Status tidak valid' });
  }
  db.query<ResultSetHeader>(
    'UPDATE bookings SET status = ? WHERE id = ?',
    [status, req.params.id],
    (err, result) => {
      if (err) return res.status(500).json({ message: err.message });
      if (result.affectedRows === 0) return res.status(404).json({ message: 'Booking tidak ditemukan' });
      res.json({ message: `Status booking diubah ke ${status}` });
    }
  );
});

export default router;
