// Exécute un ou plusieurs scripts SQL dans une base PostgreSQL neuve (PGlite, en mémoire)
// et affiche le résultat de chaque requête qui renvoie des lignes.
// Usage : node outils/executer.mjs sql/06_chapitre6.sql [autre.sql ...]
import { PGlite } from '@electric-sql/pglite';
import { readFileSync } from 'node:fs';

const fichiers = process.argv.slice(2);
if (fichiers.length === 0) {
  console.error('Usage : node outils/executer.mjs fichier.sql [...]');
  process.exit(1);
}

const db = new PGlite();
await db.exec("SET datestyle = 'ISO, DMY'");
let erreurs = 0;

for (const f of fichiers) {
  console.log(`\n##### ${f}`);
  const texte = readFileSync(f, 'utf8');
  // Un bloc = tout ce qui précède un point-virgule de fin de ligne.
  const blocs = texte.split(/;[ \t]*(?:--[^\n]*)?(?:\r?\n|$)/).map(b => b.trim()).filter(b => b.replace(/--.*$/gm, '').trim());
  for (const bloc of blocs) {
    const titre = (bloc.match(/^--\s*(.*)$/m) || [])[1];
    try {
      const r = await db.query(bloc);
      if (r.fields && r.fields.length) {
        console.log(`\n-- ${titre ?? bloc.split('\n').find(l => !l.startsWith('--'))}`);
        const noms = r.fields.map(c => c.name);
        console.log(noms.join(' | '));
        for (const ligne of r.rows) {
          console.log(noms.map(n => format(ligne[n])).join(' | '));
        }
        console.log(`(${r.rows.length} ligne${r.rows.length > 1 ? 's' : ''})`);
      }
    } catch (e) {
      erreurs++;
      console.log(`\n!!! ERREUR : ${e.message}\n${bloc.slice(0, 300)}`);
    }
  }
}

function format(v) {
  if (v === null || v === undefined) return 'NULL';
  if (v instanceof Date) {
    const iso = v.toISOString();
    return iso.endsWith('T00:00:00.000Z') ? iso.slice(0, 10) : iso.slice(0, 16).replace('T', ' ');
  }
  return String(v);
}

await db.close();
console.log(erreurs ? `\n${erreurs} erreur(s).` : '\nAucune erreur.');
process.exit(erreurs ? 1 : 0);
