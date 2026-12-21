// Sidebar navigation (markup: app/admin/custom_admin_header.rb, breakpoint: admin_theme/_header.scss).
// Wide screens: the toggle hides the sidebar, remembered in a cookie the header reads. Narrow screens: it opens a drawer.
$(function() {
  const header = document.querySelector('.custom_admin_header');
  const sideNav = header && header.querySelector('.side-nav');
  if (!sideNav) return;

  const toggle = header.querySelector('.nav-toggle');
  const userMenu = header.querySelector('.user-nav');
  const isDrawer = () => window.matchMedia('(max-width: 1024px)').matches;

  function setCookie(name, value) {
    document.cookie = `${name}=${encodeURIComponent(value)}; path=/admin; max-age=31536000; SameSite=Lax`;
  }

  function syncExpanded() {
    const expanded = isDrawer() ? header.classList.contains('is-nav-open') : !header.classList.contains('is-nav-collapsed');
    toggle.setAttribute('aria-expanded', expanded);
  }

  function setDrawerOpen(open) {
    header.classList.toggle('is-nav-open', open);
    syncExpanded();
    const focusTarget = open && sideNav.querySelector('.is-current, summary');
    if (focusTarget) focusTarget.focus();
  }

  function setCollapsed(collapsed) {
    header.classList.toggle('is-nav-collapsed', collapsed);
    setCookie('admin_nav_collapsed', collapsed ? '1' : '0');
    syncExpanded();
  }

  toggle.addEventListener('click', () => {
    if (isDrawer()) setDrawerOpen(!header.classList.contains('is-nav-open'));
    else setCollapsed(!header.classList.contains('is-nav-collapsed'));
  });
  header.querySelector('.side-nav__backdrop').addEventListener('click', () => setDrawerOpen(false));

  // toggle does not bubble, so listen in the capture phase
  sideNav.addEventListener('toggle', () => {
    const open = [...sideNav.querySelectorAll('.nav-group[open]')].map(group => group.dataset.group);
    setCookie('admin_nav_groups', open.join(','));
  }, true);

  document.addEventListener('click', event => {
    if (userMenu.open && !userMenu.contains(event.target)) userMenu.open = false;
  });
  document.addEventListener('keydown', event => {
    if (event.key !== 'Escape') return;
    if (userMenu.open) userMenu.open = false;
    else if (header.classList.contains('is-nav-open')) setDrawerOpen(false);
  });
  window.addEventListener('resize', () => {
    if (!isDrawer()) header.classList.remove('is-nav-open');
    syncExpanded();
  });
  syncExpanded();
});
