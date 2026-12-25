// The share box, the same in all four games. Each game passes in its post, its image and its buttons' jobs.
// A link to X, Facebook, Bluesky or email can only carry words, so the image travels in one of three ways:
//   phones: "Share image" hands it to the app you pick
//   computers: clicking a logo copies it, ready to paste into the post
//   everywhere: the link brings a picture of the game, from the og:image line at the top of each game's page
(() => {
 const LOGO = {                                                            // Facebook, X and Bluesky: Simple Icons (CC0)
  Facebook: 'M9.101 23.691v-7.98H6.627v-3.667h2.474v-1.58c0-4.085 1.848-5.978 5.858-5.978.401 0 .955.042 1.468.103a8.68 8.68 0 0 1 1.141.195v3.325a8.623 8.623 0 0 0-.653-.036 26.805 26.805 0 0 0-.733-.009c-.707 0-1.259.096-1.675.309a1.686 1.686 0 0 0-.679.622c-.258.42-.374.995-.374 1.752v1.297h3.919l-.386 2.103-.287 1.564h-3.246v8.245C19.396 23.238 24 18.179 24 12.044c0-6.627-5.373-12-12-12s-12 5.373-12 12c0 5.628 3.874 10.35 9.101 11.647Z',
  X: 'M14.234 10.162 22.977 0h-2.072l-7.591 8.824L7.251 0H.258l9.168 13.343L.258 24H2.33l8.016-9.318L16.749 24h6.993zm-2.837 3.299-.929-1.329L3.076 1.56h3.182l5.965 8.532.929 1.329 7.754 11.09h-3.182z',
  Bluesky: 'M5.202 2.857C7.954 4.922 10.913 9.11 12 11.358c1.087-2.247 4.046-6.436 6.798-8.501C20.783 1.366 24 .213 24 3.883c0 .732-.42 6.156-.667 7.037-.856 3.061-3.978 3.842-6.755 3.37 4.854.826 6.089 3.562 3.422 6.299-5.065 5.196-7.28-1.304-7.847-2.97-.104-.305-.152-.448-.153-.327 0-.121-.05.022-.153.327-.568 1.666-2.782 8.166-7.847 2.97-2.667-2.737-1.432-5.473 3.422-6.3-2.777.473-5.899-.308-6.755-3.369C.42 10.04 0 4.615 0 3.883c0-3.67 3.217-2.517 5.202-1.026',
  Email: 'M1 5.5A2.5 2.5 0 0 1 3.5 3h17A2.5 2.5 0 0 1 23 5.5v.7l-11 7-11-7zM1 8.6v9.9A2.5 2.5 0 0 0 3.5 21h17a2.5 2.5 0 0 0 2.5-2.5V8.6l-11 7z'
 };
 const phone = matchMedia('(hover: none) and (pointer: coarse)').matches;
 const paste = /mac/i.test(navigator.platform) ? 'Command+V' : 'Ctrl+V';
 const canCopy = typeof ClipboardItem !== 'undefined' && !!navigator.clipboard?.write;

 // post: {text, url}   done: is there a result image?   image: () => promise of the image file   legend: a line about the image
 window.openShareBox = ({ post, game, done, image, save, home, legend = '' }) => {
  let box = document.getElementById('socialResultDialog');
  if (!box) { box = document.createElement('dialog'); box.id = 'socialResultDialog'; box.setAttribute('aria-labelledby', 'socialResultHeading'); document.body.append(box); }
  box.innerHTML = '<div class="share-head"><h2 id="socialResultHeading"></h2></div><div class="share-logos"></div>' +
   '<textarea readonly aria-label="Your post: the words and the link"></textarea><div class="share-more"></div><p class="share-status" role="status"></p>';
  const [head, logos, words, more, status] = box.children, say = text => { status.textContent = text; };
  const button = (label, job) => { const b = document.createElement('button'); b.type = 'button'; b.textContent = label; b.onclick = job; return b; };
  const line = text => { const p = document.createElement('p'); p.textContent = text; logos.before(p); };
  head.firstChild.textContent = done ? 'Share your result' : 'Share this puzzle';
  head.append(button('Close', () => box.close()));
  words.value = post.text;

  let file = null;                                                         // the image, once it is drawn
  const copyImage = () => navigator.clipboard.write([new ClipboardItem({ 'image/png': file || image() })]);
  if (done) {
   const picture = document.createElement('img'); picture.className = 'share-image'; picture.alt = 'Your spoiler-free result board, including help colors'; logos.before(picture);
   image().then(drawn => {
    file = drawn; const url = URL.createObjectURL(file); picture.onload = () => URL.revokeObjectURL(url); picture.src = url;
    if (!phone) return;
    if (!navigator.canShare?.({ files: [file] })) { line('Tap a logo to start a post. The link brings a picture of the game. To show your own board instead, save the image and add it to the post.'); return; }
    const send = button('Share image', () => navigator.share({ files: [file] }).catch(e => { if (e.name !== 'AbortError') say('Sharing didn\u2019t work here. Use Save image instead.'); }));
    send.className = 'share-send'; logos.before(send);
    line('Share image puts your board in the app you pick. The logos send the words and the link, which brings a picture of the game.');
   }).catch(() => picture.remove());
   if (legend) line(legend);
   if (!phone) line('Click a logo to start a post. The link brings a picture of the game. To show your own board instead, ' + (canCopy ? `press ${paste} in the post` : 'save the image and add it to the post') + ' (not on Facebook).');
  } else line('Pick a logo to start a post with a link to this puzzle.');

  const e = encodeURIComponent, site = {
   Facebook: 'https://www.facebook.com/sharer/sharer.php?u=' + e(post.url),
   X: 'https://x.com/intent/tweet?text=' + e(post.text),
   Bluesky: 'https://bsky.app/intent/compose?text=' + e(post.text),
   Email: 'mailto:?subject=' + e('Biostats ' + game) + '&body=' + e(post.text)
  };
  for (const [name, url] of Object.entries(site)) {
   const a = document.createElement('a'); a.href = url; a.title = name; a.setAttribute('aria-label', name); a.rel = 'noopener noreferrer';
   if (name !== 'Email') a.target = '_blank';
   a.innerHTML = `<svg viewBox="0 0 24 24" aria-hidden="true"><path d="${LOGO[name]}"/></svg>`;
   a.onclick = () => {
    if (phone || !done) return;
    if (name === 'Facebook') navigator.clipboard?.writeText(post.text).then(() => say(`Words copied. Paste them into your post with ${paste}.`), () => {});
    else if (canCopy) copyImage().then(() => say(`Image copied. Paste it into your post with ${paste}.`), () => say('The image couldn\u2019t be copied. Use Save image, then add it to your post.'));
   };
   logos.append(a);
  }

  more.append(button('Copy post', () => navigator.clipboard.writeText(words.value).then(() => say('Post copied.'), () => { words.focus(); words.select(); say(`Press ${paste.replace('V', 'C')} to copy.`); })));
  if (done) {
   if (canCopy) more.append(button('Copy image', () => copyImage().then(() => say('Image copied. Paste it into your post.'), () => say('The image couldn\u2019t be copied. Use Save image instead.'))));
   more.append(button('Save image', async () => { await save(); say('Image saved. Add it to your post.'); }), button('All games', home));
  }
  if (!box.open) box.showModal();
  words.style.height = words.scrollHeight + 4 + 'px';                      // tall enough to show the whole link
 };
})();
