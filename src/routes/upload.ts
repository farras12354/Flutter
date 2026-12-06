import { Router, Request, Response } from 'express';
import cloudinary from '../config/cloudinary';
import { upload } from '../middleware/upload';

const router = Router();

// POST /api/upload - Upload satu gambar ke Cloudinary
router.post('/', upload.single('image'), async (req: Request, res: Response) => {
  if (!req.file) {
    return res.status(400).json({ message: 'File gambar wajib diunggah (field: image)' });
  }

  try {
    // Upload buffer ke Cloudinary menggunakan upload_stream
    const uploadStream = cloudinary.uploader.upload_stream(
      {
        folder: 'rentcar_ujilevel',
        resource_type: 'image',
      },
      (error, result) => {
        if (error || !result) {
          return res.status(500).json({
            message: 'Gagal mengunggah gambar ke Cloudinary',
            error: error?.message,
          });
        }

        res.status(200).json({
          message: 'Gambar berhasil diunggah ke Cloudinary',
          url: result.secure_url,
          public_id: result.public_id,
          format: result.format,
          width: result.width,
          height: result.height,
        });
      }
    );

    uploadStream.end(req.file.buffer);
  } catch (error: any) {
    res.status(500).json({ message: error.message });
  }
});

export default router;
