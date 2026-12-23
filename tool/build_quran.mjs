// Builds assets/quran/quran.json from pinned npm packages. Run: node tool/build_quran.mjs <node_modules dir>
import fs from 'node:fs'; import path from 'node:path'; import { pathToFileURL } from 'node:url';
const nm = path.resolve(process.argv[2]);
const read = f => JSON.parse(fs.readFileSync(path.join(nm, 'quran-json/dist', f)));
const meta = await import(pathToFileURL(path.join(nm, 'quran-meta/dist/hafs.js')));
const [ar, id, en, tl] = ['quran.json','quran_id.json','quran_en.json','quran_transliteration.json'].map(read);
const trName = read('chapters/id/index.json'), enName = read('chapters/en/index.json');
// Footnote reference numbers ("Kursi-Nya96)") are removed: the footnotes themselves are not shipped.
const clean = s => s.replace(/(?<=[^\s\d(])\s?\d{1,4}\)/g, '').replace(/\u00AD/g, '').trim();
const surahs = [], ayahs = [];
ar.forEach((s, i) => {
  surahs.push([s.id, s.name, s.transliteration, trName[i].translation, enName[i].translation, s.type, s.verses.length, ayahs.length]);
  s.verses.forEach((v, j) => {
    const a = j + 1;
    ayahs.push([s.id, a, meta.findJuz(s.id, a), meta.findPage(s.id, a), v.text,
      clean(id[i].verses[j].translation), clean(en[i].verses[j].translation), tl[i].verses[j].transliteration]);
  });
});
if (surahs.length !== 114 || ayahs.length !== 6236) throw new Error('count check failed');
if (new Set(ayahs.map(a => a[2])).size !== 30 || new Set(ayahs.map(a => a[3])).size !== 604) throw new Error('juz/page check failed');
for (let k = 1; k < ayahs.length; k++) for (const c of [2, 3]) { const d = ayahs[k][c] - ayahs[k-1][c]; if (d < 0 || d > 1) throw new Error('order check failed at ' + k); }
fs.writeFileSync('assets/quran/quran.json', JSON.stringify({ surahs, ayahs }));
const starts = [...Array(30)].map((_, i) => { const a = ayahs.find(x => x[2] === i + 1); return `${a[0]}:${a[1]} p${a[3]}`; });
console.log('ok', surahs.length, ayahs.length, starts.join(' | '));
