import mysql from 'mysql2';
import dotenv from 'dotenv';

dotenv.config();

// Konfigurasi koneksi MySQL (mendukung Aiven MySQL baik via URL maupun variabel terpisah)
const db = process.env.DATABASE_URL
  ? mysql.createPool({
      uri: process.env.DATABASE_URL,
      ssl: {
        rejectUnauthorized: false,
      },
      waitForConnections: true,
      connectionLimit: 10,
      queueLimit: 0,
    })
  : mysql.createPool({
      host: process.env.DB_HOST || 'localhost',
      port: Number(process.env.DB_PORT) || 3306,
      user: process.env.DB_USER || 'root',
      password: process.env.DB_PASSWORD || '',
      database: process.env.DB_NAME || 'defaultdb',
      ssl: process.env.DB_SSL === 'true' || process.env.DB_HOST?.includes('aivencloud.com')
        ? { rejectUnauthorized: false }
        : undefined,
      waitForConnections: true,
      connectionLimit: 10,
      queueLimit: 0,
    });

// Cek koneksi saat server start
db.getConnection((err, connection) => {
  if (err) {
    console.error('❌ Gagal terhubung ke database:', err.message);
  } else {
    console.log('✅ Berhasil terhubung ke database MySQL (Aiven)!');
    connection.release();
  }
});

export default db;
