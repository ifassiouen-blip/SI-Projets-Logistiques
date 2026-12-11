// Rejoue tous les scripts du dossier sql/, chacun dans une base neuve,
// et signale ceux qui produisent une erreur.
// Usage : node outils/tout_tester.mjs
import { readdirSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const racine = join(dirname(fileURLToPath(import.meta.url)), '..');
const scripts = readdirSync(join(racine, 'sql')).filter(f => f.endsWith('.sql')).sort();
let echecs = 0;
for (const s of scripts) {
  const r = spawnSync(process.execPath, [join(racine, 'outils', 'executer.mjs'), join('sql', s)],
                      { cwd: racine, encoding: 'utf8' });
  const ok = r.status === 0;
  if (!ok) echecs++;
  console.log(`${ok ? 'OK    ' : 'ÉCHEC '} ${s}`);
  if (!ok) console.log(r.stdout.split('\n').filter(l => l.startsWith('!!!')).join('\n'));
}
console.log(`\n${scripts.length - echecs} script(s) sur ${scripts.length} sans erreur.`);
process.exit(echecs ? 1 : 0);
