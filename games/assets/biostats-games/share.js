// The finish card and the share buttons, the same in all four games.
//
// How the image gets into a post:
//   phones      Share hands it to the app you pick
//   computers   a click on a logo copies it and opens a post with the words, the board in colored squares and the link; then paste
//   everywhere  the link brings a picture of the game, from the og:image line at the top of each game's page
//
// Each game passes in
//   game     its name                              query    () => the end of this puzzle's address, such as chapter=5
//   result   () => what the player did             stamp    () => the book's stamp, as svg text
//   board    result => the board, as an svg        home     () => go to the list of games
//   squares  () => the board in colored squares, one string for each row
window.gameSharing = ({ game, result, board, squares, query, stamp, home }) => {
 const LOGO = {                                                            // Facebook, X and Bluesky: Simple Icons (CC0)
  Facebook: 'M9.101 23.691v-7.98H6.627v-3.667h2.474v-1.58c0-4.085 1.848-5.978 5.858-5.978.401 0 .955.042 1.468.103a8.68 8.68 0 0 1 1.141.195v3.325a8.623 8.623 0 0 0-.653-.036 26.805 26.805 0 0 0-.733-.009c-.707 0-1.259.096-1.675.309a1.686 1.686 0 0 0-.679.622c-.258.42-.374.995-.374 1.752v1.297h3.919l-.386 2.103-.287 1.564h-3.246v8.245C19.396 23.238 24 18.179 24 12.044c0-6.627-5.373-12-12-12s-12 5.373-12 12c0 5.628 3.874 10.35 9.101 11.647Z',
  X: 'M14.234 10.162 22.977 0h-2.072l-7.591 8.824L7.251 0H.258l9.168 13.343L.258 24H2.33l8.016-9.318L16.749 24h6.993zm-2.837 3.299-.929-1.329L3.076 1.56h3.182l5.965 8.532.929 1.329 7.754 11.09h-3.182z',
  Bluesky: 'M5.202 2.857C7.954 4.922 10.913 9.11 12 11.358c1.087-2.247 4.046-6.436 6.798-8.501C20.783 1.366 24 .213 24 3.883c0 .732-.42 6.156-.667 7.037-.856 3.061-3.978 3.842-6.755 3.37 4.854.826 6.089 3.562 3.422 6.299-5.065 5.196-7.28-1.304-7.847-2.97-.104-.305-.152-.448-.153-.327 0-.121-.05.022-.153.327-.568 1.666-2.782 8.166-7.847 2.97-2.667-2.737-1.432-5.473 3.422-6.3-2.777.473-5.899-.308-6.755-3.369C.42 10.04 0 4.615 0 3.883c0-3.67 3.217-2.517 5.202-1.026',
  Email: 'M1 5.5A2.5 2.5 0 0 1 3.5 3h17A2.5 2.5 0 0 1 23 5.5v.7l-11 7-11-7zM1 8.6v9.9A2.5 2.5 0 0 0 3.5 21h17a2.5 2.5 0 0 0 2.5-2.5V8.6l-11 7z'
 };
 const touch = matchMedia('(hover: none) and (pointer: coarse)').matches;
 const givesFiles = touch && !!navigator.canShare?.({ files: [new File(['.'], 'image.png', { type: 'image/png' })] });
 const copiesImages = typeof ClipboardItem !== 'undefined' && !!navigator.clipboard?.write;
 const paste = /mac/i.test(navigator.platform) ? 'Command+V' : 'Ctrl+V';

 const make = (tag, props = {}, ...inside) => { const el = Object.assign(document.createElement(tag), props); el.append(...inside); return el; };
 const button = (label, onclick, className = '') => make('button', { type: 'button', textContent: label, onclick, className });
 const icon = paths => `<svg viewBox="0 0 24 24" aria-hidden="true">${paths}</svg>`;

 // ---- The post: a sentence, the board in colored squares and the link ----
 const isOver = s => s.finished || s.explored;
 function post() {
  const s = result(), chapter = s.title.replace(/^(?:Chapter|Ch) \d+: /, '');
  const page = location.protocol === 'https:' ? location.origin + location.pathname                       // or, from a copy on your own computer, the one on the web
   : 'https://yanivjb.github.io/biostats-book/games/assets/biostats-games/' + location.pathname.split('/').slice(-2).join('/');
  const url = page + '?' + query(), words = `${s.finished ? 'I solved' : s.explored ? 'I tried' : 'Try'} the Biostats ${game} on \u201c${chapter}\u201d!`;
  return { url, words, text: [words, ...(isOver(s) ? squares() : []), url].join('\n') };
 }

 // ---- The image: the stamp, the game, the chapter, the finished board and the book's address, but no answers ----
 const WIDTH = 840, cell = s => Math.min(680 / s.cols, 760 / s.rows), height = s => Math.round(cell(s) * s.rows) + 386;
 async function draw(s) {
  const canvas = make('canvas', { width: WIDTH, height: height(s) }), pen = canvas.getContext('2d');
  const serif = '"Source Serif 4", Georgia, serif', sans = '"Source Sans 3", system-ui, sans-serif', w = cell(s) * s.cols, h = cell(s) * s.rows;
  await Promise.race([Promise.all([document.fonts.load('600 60px ' + serif), document.fonts.load('30px ' + sans)]).catch(() => {}), new Promise(go => setTimeout(go, 3000))]);
  const write = (text, y, font, color = '#293525') => { pen.font = font; pen.fillStyle = color; pen.fillText(text, WIDTH / 2, y, 780); };
  const place = async (svg, x, y, w, h) => {
   const picture = new Image(), url = URL.createObjectURL(new Blob([svg], { type: 'image/svg+xml' }));
   try { await new Promise((ok, no) => { setTimeout(no, 8000); picture.onload = ok; picture.onerror = no; picture.src = url; }); pen.drawImage(picture, x, y, w, h); }
   finally { URL.revokeObjectURL(url); }
  };
  pen.fillStyle = '#fff'; pen.fillRect(0, 0, WIDTH, canvas.height); pen.textAlign = 'center';
  await place(stamp(), 375, 20, 90, 112);
  write('APPLIED BIOSTATISTICS', 170, '26px ' + sans);
  write(game, 232, '600 60px ' + serif);
  write(s.title.replace(/^Chapter /, 'Ch '), 275, '32px ' + sans);
  await place(new XMLSerializer().serializeToString(board(s)), (WIDTH - w) / 2, 310, w, h);
  write('yanivjb.github.io/biostats-book', 310 + h + 46, '26px ' + sans, '#59654e');
  const blob = await new Promise(ok => canvas.toBlob(ok, 'image/png'));
  return new File([blob], `biostats-${game.toLowerCase()}-${s.id}.png`, { type: 'image/png' });
 }

 let made = {};                                                            // the image of the latest result: made.file and made.url, once made.ready
 function image() {
  const s = result(), key = JSON.stringify(s);
  if (made.key === key) return made;
  if (made.url) URL.revokeObjectURL(made.url);
  const now = made = { key };
  now.ready = draw(s).then(file => Object.assign(now, { file, url: URL.createObjectURL(file) }));
  now.ready.catch(() => { if (made === now) made = {}; });
  return now;
 }
 function picture() {
  const s = result(), now = image(), img = make('img', { className: 'result-image', alt: `${game} result, without the answers` });
  img.style.aspectRatio = WIDTH + ' / ' + height(s);                       // keeps its place until it is drawn
  if (now.url) img.src = now.url; else now.ready.then(() => { img.src = now.url; }, () => img.replaceWith(board(s)));
  return img;
 }

 // ---- Phones: the phone's own share menu ----
 // An iPhone gets the image alone, because some of its apps keep the words and drop the image when they get both.
 const wordsToo = !/iPhone|iPad|Macintosh/.test(navigator.userAgent);
 const hasMenu = () => isOver(result()) ? givesFiles : touch && !!navigator.share;
 async function openMenu() {
  const { url, words, text } = post(), now = isOver(result()) && await image().ready;
  return navigator.share(now ? { files: [now.file], ...(wordsToo && { text }) } : { text: words, url }).catch(e => { if (e.name !== 'AbortError') throw e; });
 }

 // ---- The buttons ----
 function shareButtons() {
  const { url, text } = post(), over = isOver(result()), encode = encodeURIComponent;
  const row = make('div', { className: 'share-row' }), line = make('p', { className: 'share-line' }), more = make('div', { className: 'share-more' });
  const say = words => { line.textContent = words; };
  line.setAttribute('role', 'status');
  const copyText = async (words, done) => {
   try { await navigator.clipboard.writeText(words); say(done); } catch (e) { say('Copying didn\u2019t work here.'); }
  };
  const copyImage = async done => {
   try { await navigator.clipboard.write([new ClipboardItem({ 'image/png': made.file || image().ready.then(now => now.file) })]); say(done); }
   catch (e) { say('Copying didn\u2019t work here. Save the image, then add it to your post.'); }
  };

  if (hasMenu()) {
   const share = button('', () => openMenu().catch(() => say('Sharing didn\u2019t work here. ' + (over ? 'Save the image, then add it to your post.' : 'Copy the link instead.'))), 'primary');
   share.innerHTML = icon('<path d="M12 16V2m-5 5 5-5 5 5M5 11v10h14V11" fill="none" stroke="currentColor" stroke-width="2"/>') + 'Share';
   row.append(share);
  } else {
   const sites = {
    Facebook: 'https://www.facebook.com/sharer/sharer.php?u=' + encode(url),
    X: 'https://x.com/intent/tweet?text=' + encode(text),
    Bluesky: 'https://bsky.app/intent/compose?text=' + encode(text),
    Email: 'mailto:?subject=' + encode('Biostats ' + game) + '&body=' + encode(text)
   };
   row.append(make('span', { textContent: 'Share' }));
   for (const [name, href] of Object.entries(sites)) {
    const logo = make('a', { href, title: name, rel: 'noopener noreferrer', target: name === 'Email' ? '' : '_blank', innerHTML: icon(`<path d="${LOGO[name]}"/>`) });
    logo.setAttribute('aria-label', name);
    logo.onclick = () => {
     if (!over || touch) return;
     if (name === 'Facebook') copyText(text, `Words copied. Press ${paste} in your post to add them.`);
     else if (copiesImages) copyImage(`Image copied. Press ${paste} in your post to add it.`);
    };
    row.append(logo);
   }
   if (over) say(touch ? 'Tap a logo to start a post. To add this image, save it first.'
    : (copiesImages ? `Click a logo, then press ${paste} in your post to add this image.` : 'Click a logo to start a post. To add this image, save it first.') + ' Facebook adds its own.');
  }

  if (over && copiesImages && !touch) more.append(button('Copy image', () => copyImage('Image copied.')));
  more.append(over && !touch ? button('Copy text', () => copyText(text, 'Text copied.')) : button('Copy link', () => copyText(url, 'Link copied.')));
  if (over) {
   const save = make('a', { textContent: 'Save image', onclick: () => say('Image saved.') });
   image().ready.then(now => { save.href = now.url; save.download = now.file.name; }, () => save.remove());
   more.append(save);
  }
  return [row, line, more];
 }
 const goOn = () => make('div', { className: 'completion-actions' }, button('Continue', home));

 // ---- Where they show: under the finished board, over it after a win, and from the share button at the top ----
 function card() {
  const box = document.getElementById('gardenCard'), s = result(), key = isOver(s) ? JSON.stringify(s) : '';
  box.hidden = !key;
  if (box.dataset.shows !== key && key) box.replaceChildren(picture(), ...shareButtons(), goOn());
  box.dataset.shows = key;
 }
 function open(heading, ...rest) {
  const box = document.getElementById('gardenCelebration');
  box.replaceChildren(button('Close', () => box.close(), 'completion-close'), make('h2', { id: 'gardenRewardTitle', textContent: heading }), ...rest);
  box.onclose = () => document.getElementById('shareOpen').focus({ preventScroll: true });
  if (!box.open) box.showModal();
 }
 function win(...note) { open('Congratulations!', ...note, picture(), ...shareButtons(), goOn()); }
 function share() {
  const over = isOver(result()), show = () => open(over ? 'Share your result' : 'Share this puzzle', ...(over ? [picture()] : []), ...shareButtons());
  if (hasMenu()) openMenu().catch(show); else show();
 }
 return { card, win, share };
};
