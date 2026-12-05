// Menu mobile et état de l'en-tête au défilement, partagés par toutes les pages.
(() => {
  const header = document.querySelector('header');
  const nav = header?.querySelector('nav');
  const toggle = nav?.querySelector('.menu-toggle');
  const menu = document.getElementById('site-menu');
  if (!header || !nav || !toggle || !menu) return;

  const desktop = window.matchMedia('(min-width: 861px)');
  const isOpen = () => nav.classList.contains('is-open');

  const setOpen = (open) => {
    nav.classList.toggle('is-open', open);
    document.body.classList.toggle('menu-open', open);
    toggle.setAttribute('aria-expanded', String(open));
    toggle.setAttribute('aria-label', open ? 'Fermer le menu' : 'Ouvrir le menu');
    if (open) menu.querySelector('a')?.focus();
  };

  toggle.addEventListener('click', () => setOpen(!isOpen()));
  menu.addEventListener('click', (event) => {
    if (event.target.closest('a')) setOpen(false);
  });
  document.addEventListener('click', (event) => {
    if (isOpen() && !nav.contains(event.target)) setOpen(false);
  });
  document.addEventListener('keydown', (event) => {
    if (event.key !== 'Escape' || !isOpen()) return;
    setOpen(false);
    toggle.focus();
  });
  desktop.addEventListener('change', (event) => {
    if (event.matches) setOpen(false);
  });

  const updateScrolled = () => header.classList.toggle('is-scrolled', window.scrollY > 4);
  window.addEventListener('scroll', updateScrolled, { passive: true });
  updateScrolled();
})();
