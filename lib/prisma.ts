import { PrismaClient } from "@prisma/client";
import { PrismaMariaDb } from "@prisma/adapter-mariadb";

const url = new URL(process.env.DATABASE_URL!);

// Strict TLS by default (cloud MySQL with a valid cert). Set DB_SSL=false
// for the in-cluster MySQL service, which uses a self-signed cert that
// strict TLS rejects ("self-signed certificate in certificate chain").
// Live-run fix 2026-12-10: without this, every DB query waits out the
// 10s pool timeout and the guest menu route takes ~10s.
const useSsl = process.env.DB_SSL !== "false";

const adapter = new PrismaMariaDb({
    host: url.hostname,
    port: Number(url.port) || 4000,
    user: decodeURIComponent(url.username),
    password: decodeURIComponent(url.password),
    database: url.pathname.slice(1),
    ...(useSsl ? { ssl: { minVersion: "TLSv1.2", rejectUnauthorized: true } } : {}),
    connectionLimit: 5,
    connectTimeout: 10000,
});

const globalForPrisma = global as unknown as { prisma: PrismaClient };

export const prisma = globalForPrisma.prisma || new PrismaClient({ adapter });

if (process.env.NODE_ENV !== "production") {
    globalForPrisma.prisma = prisma;
}