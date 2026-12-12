/**
 * Cria as tabelas em um banco novo (usado na subida do container da API).
 * Idempotente: não altera tabelas que já existem. Espelha lib/db/schema.ts.
 */
import { Database } from 'bun:sqlite';

const db = new Database(process.env.DATABASE_URL || 'overtime.db');

db.exec(`
  CREATE TABLE IF NOT EXISTS projects (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    name TEXT NOT NULL UNIQUE,
    created_at TEXT DEFAULT CURRENT_TIMESTAMP
  );
  CREATE TABLE IF NOT EXISTS overtime_entries (
    id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    project_id INTEGER NOT NULL REFERENCES projects(id),
    date TEXT NOT NULL,
    type TEXT NOT NULL,
    hours REAL,
    start_time TEXT,
    end_time TEXT,
    description TEXT,
    created_at TEXT DEFAULT CURRENT_TIMESTAMP,
    updated_at TEXT DEFAULT CURRENT_TIMESTAMP
  );
`);

db.close();
