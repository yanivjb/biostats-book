// Under code (or a sentence) that links to one of the book's data files: download it, copy the link, or look at the data.
// Made by scripts/build_datasets.R from scripts/data-links.js and scripts/datasets.yml.
(() => {
  const files = {{files}}, here = document.currentScript.src.replace(/[^/]*$/, '');
  const css = document.createElement('style'); css.textContent = '.data-line{font-family:"Source Sans 3",system-ui,sans-serif;font-size:.95rem;line-height:1.6;margin:.2rem 0 1.4rem;color:var(--book-soft,#57606a);overflow-wrap:anywhere}.data-line b{font-weight:600}'; document.head.append(css);
  // A file on another site: fetch it so it saves instead of opening as text. If that site does not allow it, follow the link.
  const saveFile = a => { if (new URL(a.href).origin == location.origin || a.protocol == 'file:') return;
    a.addEventListener('click', async e => { e.preventDefault();
      try { const r = await fetch(a.href); if (!r.ok) throw 0; const t = document.createElement('a'); t.href = URL.createObjectURL(await r.blob()); t.download = a.dataset.name; t.click(); setTimeout(() => URL.revokeObjectURL(t.href), 5000); }
      catch { location.href = a.href; } }); };
  const line = f => { const d = document.createElement('div'), b = document.createElement('b'), get = document.createElement('a'), copy = document.createElement('a'), look = document.createElement('a'); d.className = 'data-line';
    b.textContent = f.file + ':'; get.textContent = 'Download'; get.href = /^http/.test(f.download) ? f.download : here + f.download; get.download = get.dataset.name = f.file; saveFile(get);
    copy.textContent = 'Copy the link'; copy.href = f.copy;
    copy.onclick = e => { e.preventDefault(); const said = t => { copy.textContent = t; setTimeout(() => copy.textContent = 'Copy the link', 1500); };
      navigator.clipboard ? navigator.clipboard.writeText(f.copy).then(() => said('Copied'), () => window.prompt('Copy this link:', f.copy)) : window.prompt('Copy this link:', f.copy); };
    look.textContent = 'Look at the data'; look.href = here + f.name + '.html'; d.append(b, ' ', get, ' \u00b7 ', copy, ' \u00b7 ', look); return d; };
  const run = () => { const done = new Set();
    const add = (f, after) => { if (done.has(f.name)) return; done.add(f.name); after.after(line(f)); };
    document.querySelectorAll('pre, p a[href], li a[href], [data-file]').forEach(e => {
      if (e.dataset.file) { const f = files.find(f => f.name == e.dataset.file); if (f) { done.add(f.name); e.append(line(f)); } return; }
      const text = e.tagName == 'A' ? e.href : e.textContent;
      files.filter(f => text.includes(f.url)).forEach(f => add(f, e.closest('details') || e.closest('.code') || e.closest('.code-copy-outer-scaffold') || e.closest('div.sourceCode, .cell') || e.closest('p, li') || e));
    }); };
  document.readyState == 'loading' ? document.addEventListener('DOMContentLoaded', run) : run();
})();
