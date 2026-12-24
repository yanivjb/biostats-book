{
const D = JSON.parse(document.getElementById('data').textContent), $ = id => document.getElementById(id), C = D.columns, n = D.cells[0].length;
const el = (tag, text, cls) => { const e = document.createElement(tag); if (text != null) e.textContent = text; if (cls) e.className = cls; return e; };
const blank = v => v === '' || v === 'NA' || v === 'na', nice = x => Number(x.toPrecision(4)).toLocaleString('en-US', {maximumFractionDigits: 6, useGrouping: Math.abs(x) >= 1e4});
let c = 0, sort = null, pick = null, shown = 60, rows = [];

// the spreadsheet
const draw = () => {
  const q = $('find').value.trim().toLowerCase();
  rows = [...Array(n).keys()].filter(i => (!pick || pick.keep(D.cells[pick.col][i])) && (!q || D.cells.some(v => v[i].toLowerCase().includes(q))));
  if (sort) { const v = D.cells[sort.col], num = C[sort.col].kind == 'number';
    rows.sort((a, b) => blank(v[a]) - blank(v[b]) || sort.way * (num ? v[a] - v[b] : v[a].localeCompare(v[b], 'en', {numeric: true}))); }
  const body = document.querySelector('tbody'); body.replaceChildren(...rows.slice(0, shown).map(i => { const tr = el('tr'); tr.append(el('th', i + 1));
    C.forEach((k, j) => { const v = D.cells[j][i], td = el('td', blank(v) ? 'NA' : v, (k.kind == 'number' ? 'num' : '') + (blank(v) ? ' na' : '')); if (v.length > 28) td.title = v; tr.append(td); }); return tr; }));
  $('more').hidden = rows.length <= shown; $('clear').hidden = !pick && !q;
  $('count').textContent = rows.length == n ? n.toLocaleString('en-US') + ' rows' : rows.length.toLocaleString('en-US') + ' of ' + n.toLocaleString('en-US') + ' rows' + (pick ? ', where ' + C[pick.col].name + ' is ' + pick.what : '');
};
const mark = el('style'); document.head.append(mark);
const head = () => { const tr = el('tr'); tr.append(el('th'));
  C.forEach((k, j) => { const th = el('th', null, k.kind == 'number' ? 'num' : ''), b = el('button', k.name + (sort && sort.col == j ? (sort.way > 0 ? ' \u25B2' : ' \u25BC') : '')); b.type = 'button'; b.title = j == c ? 'Sort by this column' : 'See what is in this column';
    b.onclick = () => { if (j == c) { sort = sort && sort.col == j ? (sort.way > 0 ? {col: j, way: -1} : null) : {col: j, way: 1}; head(); draw(); } else go(j); };
    if (sort && sort.col == j) th.setAttribute('aria-sort', sort.way > 0 ? 'ascending' : 'descending'); th.append(b); tr.append(th); });
  document.querySelector('thead').replaceChildren(tr); };

// the tour: one column at a time
const choose = (what, keep, b) => { const same = pick && pick.what == what && pick.col == c; pick = same ? null : {col: c, what, keep}; document.querySelectorAll('#chart button').forEach(x => x.classList.toggle('on', !same && x == b)); shown = 60; draw(); };
const chart = () => { const box = $('chart'), k = C[c], v = D.cells[c].filter(x => !blank(x)); box.replaceChildren(); let facts = [];
  const bar = (what, keep) => { const b = el('button'); b.type = 'button'; b.onclick = () => choose(what, keep, b); if (pick && pick.col == c && pick.what == what) b.className = 'on'; return b; };
  if (k.kind == 'number' && v.length) {
    const x = v.map(Number).sort((a, b) => a - b), lo = x[0], hi = x[x.length - 1], mid = (x[(x.length - 1) >> 1] + x[x.length >> 1]) / 2, whole = x.every(Number.isInteger);
    facts.push('From ' + nice(lo) + ' to ' + nice(hi) + ', with a median of ' + nice(mid) + '.');
    if (hi > lo) { const bins = whole && hi - lo < 24 ? hi - lo + 1 : 20, w = whole && hi - lo < 24 ? 1 : (hi - lo) / bins, count = Array(bins).fill(0), at = z => Math.min(bins - 1, Math.floor((z - lo) / w + 1e-9)); x.forEach(z => count[at(z)]++);
      const top = Math.max(...count), bars = el('div', null, 'bars'); count.forEach((m, i) => { const a = lo + i * w, what = w == 1 && whole ? nice(a) : nice(a) + ' to ' + nice(a + w), b = bar(what, z => !blank(z) && at(+z) == i); b.style.setProperty('--h', (m ? Math.max(3, 100 * m / top) : 0) + '%'); b.title = what + ': ' + m + (m == 1 ? ' row' : ' rows'); b.setAttribute('aria-label', b.title); bars.append(b); });
const up = el('div', null, 'up'), ends = el('div', null, 'ends'), plot = el('div', null, 'plot'); up.append(el('span', top), el('span', 0)); ends.append(el('span', nice(lo)), el('span', nice(hi)));
      up.title = 'Number of rows'; plot.append(up, bars, ends, el('div', k.name, 'along')); box.append(plot); }
  } else if (v.length) {
    const count = new Map(); v.forEach(z => count.set(z, (count.get(z) || 0) + 1)); const by = [...count].sort((a, b) => b[1] - a[1]);
    facts.push(by.length == v.length ? 'Every value is different.' : by.length + ' different value' + (by.length == 1 ? '.' : 's.'));
    if (k.odd) facts.push('Not a number: ' + k.odd + '. That is why R reads this column as text.');
    if (by.length < v.length && (by.length <= 12 || by[0][1] > v.length / 20)) { const list = el('div', null, 'kinds'); by.slice(0, 7).forEach(([z, m]) => { const b = bar(z, y => y === z), i = el('i'); i.style.setProperty('--w', 100 * m / by[0][1] + '%'); b.append(el('span', z), i, el('span', m)); list.append(b); }); box.append(list); if (by.length > 7) box.append(el('p', 'and ' + (by.length - 7) + ' more', 'hint')); }
  }
  const gone = n - v.length; if (gone) facts.push(gone == n ? 'Every row is missing (NA).' : gone + ' of ' + n + ' rows are missing (NA).');
  if (box.querySelector('button')) box.append(el('p', 'Click a bar to see just those rows.', 'hint'));
  $('facts').textContent = facts.join(' '); };
const go = j => { c = j; $('name').textContent = C[c].name; $('note').textContent = C[c].note; $('which').value = c; $('back').disabled = c == 0; $('next').disabled = c == C.length - 1; chart(); head();
  mark.textContent = `td:nth-child(${c + 2}){background:#fff2fb}thead th:nth-child(${c + 2}){background:#ffe6f7}`;
  const s = $('sheet'), th = document.querySelectorAll('thead th')[c + 1]; s.scrollLeft = Math.max(0, th.offsetLeft - s.clientWidth / 2 + th.offsetWidth / 2); };
C.forEach((k, j) => { const o = el('option', (j + 1) + ' of ' + C.length + ': ' + k.name); o.value = j; $('which').append(o); });
$('which').onchange = e => go(+e.target.value); $('back').onclick = () => go(c - 1); $('next').onclick = () => go(c + 1);
$('find').oninput = () => { shown = 60; draw(); }; $('more').onclick = () => { shown += 200; draw(); };
$('clear').onclick = () => { pick = null; $('find').value = ''; chart(); draw(); };
document.querySelectorAll('[data-copy]').forEach(b => b.onclick = e => { e.preventDefault(); const link = b.tagName == 'A', said = ok => { b.classList.toggle('done', ok); if (link) b.textContent = ok ? 'Copied' : 'Copy the link'; };
  navigator.clipboard.writeText(b.dataset.copy).then(() => { said(true); setTimeout(() => said(false), 1500); }, () => window.prompt('Copy this:', b.dataset.copy)); });
draw(); go(0);
}
// A file on another site: fetch it so it saves instead of opening as text. If that site does not allow it, follow the link.
const saveFile = a => { if (new URL(a.href).origin == location.origin || a.protocol == 'file:') return;
  a.addEventListener('click', async e => { e.preventDefault();
    try { const r = await fetch(a.href); if (!r.ok) throw 0; const t = document.createElement('a'); t.href = URL.createObjectURL(await r.blob()); t.download = a.dataset.name; t.click(); setTimeout(() => URL.revokeObjectURL(t.href), 5000); }
    catch { location.href = a.href; } }); };
saveFile(document.querySelector('.get a'));
