// Shows the samples that app.R takes, one after the other: the petals on a sheet, and the mean in the histogram
{
  const app = document.querySelector('.app'), find = what => app.querySelector(what), sheet = find('.sheet'), hist = find('.hist');
  const WIDEST = 2.2, BIN = 0.05;                                        // where the x-axis ends, and how wide the bars are
  const at = area => `${100 * area / WIDEST}%`, two = number => number.toFixed(2);

  // ---- The sheet: each petal is as large as its area says ----
  const PIXELS = { P: [7529, 7286, 8669], X: [10595, 9087, 9459, 9466, 9075] };      // how large the petals in petals.webp are (style.css cuts them out)
  function petal(kind, area, i, k) {
    const any = (31 * k + 17 * i) % 97, which = any % PIXELS[kind].length;
    return `<i style="--i:${i};--size:${Math.sqrt(area / PIXELS[kind][which])};--turned:${any * 7 % 30 - 15}deg"><b class="petal ${kind}${which + 1}"></b>${two(area)}</i>`;
  }
  function lay({ k, kinds, areas, mean, sd }, slowly) {
    sheet.classList.toggle('slowly', slowly); sheet.style.setProperty('--n', areas.length);
    sheet.innerHTML = `<p><strong>Sample ${k}</strong> <span class="found"><span class="blue">mean <strong>${two(mean)}</strong></span> <span>sd <strong>${two(sd)}</strong></span></span></p>
      <div class="petals n${areas.length}">${areas.map((area, i) => petal(kinds[i], area, i, k)).join('')}</div>`;
  }

  // ---- The histogram: every sample is a block. The newest one is blue ----
  hist.insertAdjacentHTML('afterbegin', '<div class="blocks"><div class="counts"></div></div>');
  const blocks = find('.blocks'), bars = Array.from({ length: WIDEST / BIN }, (_, b) => {
    const bar = document.createElement('i'); bar.className = 'bar'; bar.style.left = at((b - .5) * BIN); blocks.append(bar); return bar;
  });
  const newest = document.createElement('i'); newest.className = 'newest'; blocks.append(newest);
  for (let area = 0; area <= 2; area += .5) find('.axis').insertAdjacentHTML('beforeend', `<span style="left:${at(area)}">${area.toFixed(1)}</span>`);

  let marked;                                                            // where the blue block is: its bar, and how many blocks are below it
  function pile(estimates) {
    const counts = bars.map(() => 0); for (const mean of estimates) counts[Math.round(mean / BIN)]++;
    const most = Math.max(10, ...counts), block = 100 / most, step = [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000].find(s => s * block >= 14);
    bars.forEach((bar, b) => { bar.style.height = `${counts[b] * block}%`; bar.style.setProperty('--blocks', counts[b]); });
    blocks.classList.toggle('many', most > 40);                          // then the blocks are too thin to tell them apart
    find('.counts').innerHTML = Array.from({ length: Math.floor(most / step) + 1 }, (_, i) => `<div style="bottom:${i * step * block}%"><span>${i * step}</span></div>`).join('');
    find('.so-many').textContent = `${estimates.length} sample${estimates.length === 1 ? '' : 's'}`;
    if (marked) Object.assign(newest.style, { left: at((marked.bar - .5) * BIN), bottom: `${marked.below * block}%`, height: `${block}%` });
  }
  function mark(mean, earlier, parameter) {                              // the estimate from the sample on the sheet
    const bar = Math.round(mean / BIN), name = find('.blue.name');
    marked = { bar, below: earlier.filter(other => Math.round(other / BIN) === bar).length };
    find('.blue.line').style.left = at(mean); find('.blue.name strong').textContent = two(mean);
    name.style.left = at(parameter < .4 ? Math.max(mean, parameter) : mean); name.classList.toggle('before', mean < parameter && mean > .4);         // its name stays away from the red line
  }
  function sum_up(after) {                                               // what all samples so far tell us
    const { mean_of_means, mean_of_sds, se = null } = after ?? {};
    app.querySelectorAll('.so-far span strong').forEach((number, i) => { number.textContent = after ? two([mean_of_means, mean_of_sds][i]) : ''; });
    hist.classList.toggle('repeated', se !== null); if (se === null) return;
    hist.style.setProperty('--se', at(se)); find('.se strong').textContent = se.toFixed(3);
  }

  // ---- One sample after the other. The first ones take their time ----
  const calm = matchMedia('(prefers-reduced-motion: reduce)');
  let turn = 0, copy;
  const wait = time => new Promise(done => setTimeout(done, time));
  function shrink(time) {                                                // the sheet becomes a block, as in 8.2
    const from = sheet.getBoundingClientRect(), to = newest.getBoundingClientRect(), home = app.getBoundingClientRect();
    copy = sheet.cloneNode(true); copy.className = 'sheet flying'; app.append(copy);
    Object.assign(copy.style, { left: `${from.left - home.left}px`, top: `${from.top - home.top}px`, width: `${from.width}px`, height: `${from.height}px` });
    copy.animate([{}, { transform: `translate(${to.left - from.left}px, ${to.top - from.top}px) scale(${to.width / from.width}, ${to.height / from.height})` }], { duration: time, easing: 'ease-in-out', fill: 'forwards' });
    return wait(time);
  }

  async function show({ combination, title, n, parameter, so_far, before, new: samples }) {
    const mine = ++turn, estimates = [...so_far], alone = samples.length === 1; let looked = -Infinity;
    copy?.remove(); marked = null; pile(estimates); sum_up(before); hist.classList.remove('estimated');
    hist.style.setProperty('--parameter', at(parameter)); hist.classList.toggle('right', parameter > WIDEST / 2); find('.red.name strong').textContent = two(parameter); find('.axis .n').textContent = n; find('.title').innerHTML = title;
    app.querySelectorAll('[data-cell]').forEach(cell => cell.classList.toggle('now', cell.dataset.cell === combination));

    for (const [i, sample] of samples.entries()) {
      const last = i === samples.length - 1, time = calm.matches ? 0 : alone ? 2000 : Math.max(35, 1100 * .7 ** i);
      const look = () => { lay(sample, alone && time > 0); mark(sample.mean, estimates, parameter); pile(estimates); looked = performance.now(); };
      if (time > 300) {
        hist.classList.remove('estimated'); look();
        await wait(time * .65); if (mine !== turn) return;
        await shrink(time * .35); if (mine !== turn) return; copy.remove();
      } else {
        if (time) await wait(time); if (mine !== turn) return;
        if (last || performance.now() - looked > 250) look();            // when we are in a hurry, we don't see every sheet
      }
      estimates.push(sample.mean); pile(estimates); sum_up(sample.after); hist.classList.add('estimated');
      if (time > 300 && !last) await wait(time * .3); if (mine !== turn) return;
    }
    const { k, mean, sd, after: { mean_of_means, mean_of_sds, se } } = samples.at(-1);
    find('.in-words').textContent = `Sample ${k}, ${n} plants: mean ${two(mean)}, standard deviation ${two(sd)}. Parameter ${two(parameter)}.`
      + (k === 1 ? '' : ` From all ${k} samples: mean of means ${two(mean_of_means)}, mean of sds ${two(mean_of_sds)}` + (se === null ? '.' : `, standard error ${se.toFixed(3)}.`));
  }
  Shiny.addCustomMessageHandler('samples', show);

  // ---- What students type stays in their own browser ----
  const boxes = app.querySelectorAll('.yours input, .yours textarea'), KEY = 'minimizing-sampling-error';
  try { JSON.parse(localStorage.getItem(KEY) || '[]').forEach((text, i) => boxes[i].value = text); } catch {}
  find('.yours').addEventListener('input', () => { try { localStorage.setItem(KEY, JSON.stringify([...boxes].map(box => box.value))); } catch {} });

  // ---- In the book: the app gets the room it needs, so it has no scrollbar ----
  const room = window.frameElement?.closest('.shinylive-container');
  if (room) { document.documentElement.style.overflow = 'hidden'; new ResizeObserver(() => room.style.height = `${app.offsetHeight}px`).observe(app); }
}
