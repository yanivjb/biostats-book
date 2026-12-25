// Light or dark: the games follow the choice the reader made with the book's switch.
(() => {
 const follow = () => {
  let dark = false;
  try { dark = localStorage.getItem('quarto-color-scheme') === 'alternate'; } catch (e) {}
  document.documentElement.classList.toggle('dark', dark);
 };
 follow();
 addEventListener('storage', follow);   // the switch was used while a game is open
})();
