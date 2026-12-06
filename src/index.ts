import express, { Request, Response } from 'express';
import dotenv from 'dotenv';
import authRouter from './routes/auth';
import usersRouter from './routes/users';
import carsRouter from './routes/cars';
import bookingsRouter from './routes/bookings';
import uploadRouter from './routes/upload';

dotenv.config();

const app = express();
const PORT = process.env.PORT || 3000;

app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Endpoint Info
app.get('/', (req: Request, res: Response) => {
  res.json({
    message: 'Server Ujilevel11 (Rent Car API) berjalan dengan baik',
    endpoints: {
      auth: {
        register: 'POST /api/auth/register',
        login: 'POST /api/auth/login',
        me: 'GET /api/auth/me (Bearer Token)',
      },
      cars: 'GET, POST, PUT, DELETE /api/cars (atau /api/data) - mendukung upload gambar',
      upload: 'POST /api/upload (form-data: image) - upload langsung ke Cloudinary',
      users: 'GET, POST, PUT, DELETE /api/users',
      bookings: 'GET /api/bookings',
    },
  });
});

// Endpoint Auth (JWT)
app.use('/api/auth', authRouter);
app.use('/auth', authRouter);

// Endpoint Upload Gambar ke Cloudinary
app.use('/api/upload', uploadRouter);
app.use('/upload', uploadRouter);

// Endpoint Data Mobil (mendukung /api/data, /api/cars, /cars)
app.use('/api/data', carsRouter);
app.use('/api/cars', carsRouter);
app.use('/cars', carsRouter);

// Endpoint Users
app.use('/api/users', usersRouter);
app.use('/users', usersRouter);

// Endpoint Bookings / Rental
app.use('/api/bookings', bookingsRouter);
app.use('/bookings', bookingsRouter);

app.listen(PORT, () => {
  console.log(`Server berjalan di http://localhost:${PORT}`);
});

export default app;
