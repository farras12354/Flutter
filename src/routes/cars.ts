import { Router, Request, Response } from 'express';
import { RowDataPacket, ResultSetHeader } from 'mysql2';
import db from '../config/db';
import cloudinary from '../config/cloudinary';
import { upload } from '../middleware/upload';

const router = Router();

// Helper untuk upload buffer file ke Cloudinary
const uploadToCloudinary = (buffer: Buffer): Promise<string> => {
  return new Promise((resolve, reject) => {
    const stream = cloudinary.uploader.upload_stream(
      { folder: 'rentcar_ujilevel', resource_type: 'image' },
      (error, result) => {
        if (error || !result) return reject(error || new Error('Gagal upload ke Cloudinary'));
        resolve(result.secure_url);
      }
    );
    stream.end(buffer);
  });
};

// GET all cars
router.get('/', (req: Request, res: Response) => {
  const query = `
    SELECT c.*, u.name AS owner_name, u.phone AS owner_phone 
    FROM cars c
    LEFT JOIN users u ON c.owner_id = u.id
    ORDER BY c.id ASC
  `;
  db.query<RowDataPacket[]>(query, (err, results) => {
    if (err) return res.status(500).json({ message: err.message });
    res.json(results);
  });
});

// GET car by ID
router.get('/:id', (req: Request, res: Response) => {
  const query = `
    SELECT c.*, u.name AS owner_name, u.phone AS owner_phone 
    FROM cars c
    LEFT JOIN users u ON c.owner_id = u.id
    WHERE c.id = ?
  `;
  db.query<RowDataPacket[]>(query, [req.params.id], (err, results) => {
    if (err) return res.status(500).json({ message: err.message });
    if (results.length === 0) return res.status(404).json({ message: 'Mobil tidak ditemukan' });
    res.json(results[0]);
  });
});

// POST new car (bisa kirim JSON atau form-data dengan file gambar 'image')
router.post('/', upload.single('image'), async (req: Request, res: Response) => {
  const body = req.body || {};
  const { owner_id, brand, model, license_plate, year, color, price_per_day, status } = body;
  let imageUrl = body.image || null;

  // Jika owner_id tidak diisi, otomatis default ke ID 1 (Admin/Owner)
  const carOwnerId = owner_id ? Number(owner_id) : 1;

  if (!brand || !model || !license_plate || !year || !price_per_day) {
    return res.status(400).json({ 
      message: 'brand, model, license_plate, year, dan price_per_day wajib diisi' 
    });
  }

  try {
    // Jika ada file gambar yang diunggah via form-data
    if (req.file) {
      imageUrl = await uploadToCloudinary(req.file.buffer);
    }

    const query = `
      INSERT INTO cars (owner_id, brand, model, license_plate, year, color, price_per_day, status, image)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    `;
    const values = [
      carOwnerId,
      brand,
      model,
      license_plate,
      year,
      color || null,
      price_per_day,
      status || 'available',
      imageUrl,
    ];

    db.query<ResultSetHeader>(query, values, (err, result) => {
      if (err) {
        if ((err as any).code === 'ER_DUP_ENTRY') {
          return res.status(409).json({ message: 'Plat nomor (license_plate) sudah terdaftar' });
        }
        return res.status(500).json({ message: err.message });
      }
      res.status(201).json({ 
        message: 'Data mobil berhasil ditambahkan', 
        id: result.insertId,
        image_url: imageUrl,
      });
    });
  } catch (error: any) {
    res.status(500).json({ message: error.message });
  }
});

// PUT update car (bisa update file gambar ke Cloudinary juga)
router.put('/:id', upload.single('image'), async (req: Request, res: Response) => {
  const body = req.body || {};
  const { owner_id, brand, model, license_plate, year, color, price_per_day, status } = body;
  let imageUrl = body.image;
  // Jika image dikirim string kosong, set ke null (hapus gambar)
  const deleteImage = body.image === '' || body.image === 'null';

  try {
    if (req.file) {
      imageUrl = await uploadToCloudinary(req.file.buffer);
    }

    const query = `
      UPDATE cars 
      SET owner_id = COALESCE(?, owner_id), 
          brand = ?, 
          model = ?, 
          license_plate = ?, 
          year = ?, 
          color = ?, 
          price_per_day = ?, 
          status = ?, 
          image = ${deleteImage ? 'NULL' : 'COALESCE(?, image)'}
      WHERE id = ?
    `;
    const values = [
      owner_id || null,
      brand,
      model,
      license_plate,
      year,
      color || null,
      price_per_day,
      status || 'available',
      ...(deleteImage ? [] : [imageUrl || null]),
      req.params.id,
    ];

    db.query<ResultSetHeader>(query, values, (err, result) => {
      if (err) {
        if ((err as any).code === 'ER_DUP_ENTRY') {
          return res.status(409).json({ message: 'Plat nomor (license_plate) sudah terdaftar' });
        }
        return res.status(500).json({ message: err.message });
      }
      if (result.affectedRows === 0) return res.status(404).json({ message: 'Mobil tidak ditemukan' });
      res.json({ message: 'Data mobil berhasil diperbarui', image_url: imageUrl });
    });
  } catch (error: any) {
    res.status(500).json({ message: error.message });
  }
});

// DELETE car
router.delete('/:id', (req: Request, res: Response) => {
  db.query<ResultSetHeader>('DELETE FROM cars WHERE id = ?', [req.params.id], (err, result) => {
    if (err) return res.status(500).json({ message: err.message });
    if (result.affectedRows === 0) return res.status(404).json({ message: 'Mobil tidak ditemukan' });
    res.json({ message: 'Data mobil berhasil dihapus' });
  });
});

export default router;
