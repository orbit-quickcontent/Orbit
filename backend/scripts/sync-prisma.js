const fs = require('fs');
const path = require('path');

function copyDirIfPresent(src, dest) {
  if (!fs.existsSync(src) || path.resolve(src) === path.resolve(dest)) return false;
  fs.mkdirSync(path.dirname(dest), { recursive: true });
  fs.cpSync(src, dest, { recursive: true, force: true });
  return true;
}

// Keep workspace-hoisted Prisma Client and engine binaries inside backend/node_modules
// so Vercel serverless tracing (Root Directory = backend) always bundles them.
const localPrisma = path.resolve(__dirname, '..', 'node_modules', '.prisma');
const rootPrisma = path.resolve(__dirname, '..', '..', 'node_modules', '.prisma');
const localClient = path.resolve(__dirname, '..', 'node_modules', '@prisma', 'client');
const rootClient = path.resolve(__dirname, '..', '..', 'node_modules', '@prisma', 'client');

if (copyDirIfPresent(rootPrisma, localPrisma)) {
  console.log('Synced .prisma into backend/node_modules/.prisma');
}
if (copyDirIfPresent(rootClient, localClient)) {
  console.log('Synced @prisma/client into backend/node_modules/@prisma/client');
}
