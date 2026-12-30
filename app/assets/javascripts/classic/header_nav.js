// Hamburger menu for narrow screens; the breakpoint lives in admin_theme/_header.scss
onPageLoad(function(signal) {
  const header = document.querySelector('.custom_admin_header');
  const toggle = header && header.querySelector('.nav-toggle');
  if (!toggle) return;

  const menu = header.querySelector('.c-nav:not(.user-nav) > .list');
  const isCollapsed = () => getComputedStyle(toggle).display !== 'none';

  function setOpen(open) {
    header.classList.toggle('is-nav-open', open);
    toggle.setAttribute('aria-expanded', open);
  }

  toggle.addEventListener('click', () => setOpen(!header.classList.contains('is-nav-open')));

  menu.addEventListener('click', event => {
    const group = event.target.closest('a:not([href])');
    if (!isCollapsed() || !group || !group.nextElementSibling) return;
    group.parentElement.classList.toggle('is-open');
  });

  document.addEventListener('click', event => {
    if (!header.contains(event.target)) setOpen(false);
  }, { signal });
  document.addEventListener('keydown', event => {
    if (event.key === 'Escape') setOpen(false);
  }, { signal });
  window.addEventListener('resize', () => {
    if (!isCollapsed()) setOpen(false);
  }, { signal });
});
