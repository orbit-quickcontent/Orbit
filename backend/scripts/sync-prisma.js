const fs = require('fs');
const path = require('path');

const localPrisma = path.resolve(__dirname, '..', 'node_modules', '.prisma');
const rootPrisma = path.resolve(__dirname, '..', '..', 'node_modules', '.prisma');
const localPrismaScope = path.resolve(__dirname, '..', 'node_modules', '@prisma');
const localClient = path.resolve(localPrismaScope, 'client');
const rootClient = path.resolve(__dirname, '..', '..', 'node_modules', '@prisma', 'client');

function copyDirIfPresent(src, dest) {
  if (!fs.existsSync(src) || path.resolve(src) === path.resolve(dest)) return false;
  fs.mkdirSync(path.dirname(dest), { recursive: true });
  fs.cpSync(src, dest, { recursive: true, force: true });
  return true;
}

if (process.argv.includes('--clean')) {
  // Only clean workspace duplicates when parent root node_modules owns the workspace install
  if (fs.existsSync(rootClient)) {
    fs.rmSync(localPrisma, { recursive: true, force: true });
    fs.rmSync(localPrismaScope, { recursive: true, force: true });
  }
  process.exit(0);
}

if (copyDirIfPresent(rootPrisma, localPrisma)) {
  console.log('Synced .prisma into backend/node_modules/.prisma');
}
if (copyDirIfPresent(rootClient, localClient)) {
  console.log('Synced @prisma/client into backend/node_modules/@prisma/client');
}
