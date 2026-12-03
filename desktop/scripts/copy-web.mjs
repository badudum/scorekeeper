// Copies the single-file app (../Scorekeeper.html) into dist/index.html for the desktop build.
import { mkdirSync, copyFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
const root = join(dirname(fileURLToPath(import.meta.url)), '..');
mkdirSync(join(root, 'dist'), { recursive: true });
copyFileSync(join(root, '..', 'Scorekeeper.html'), join(root, 'dist', 'index.html'));
console.log('copied Scorekeeper.html -> dist/index.html');
