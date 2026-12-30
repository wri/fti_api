// Sidebar navigation (markup: app/admin/custom_admin_header.rb, breakpoint: admin_theme/_header.scss).
// Wide screens: a rail of icons, each showing the panel of its group over the page on hover, click or tap. A pinned
// panel stays open beside the page, remembered in a cookie the header reads.
// Narrow screens: a drawer with the groups as an accordion.
onPageLoad(function(signal) {
  const header = document.querySelector('.custom_admin_header');
  const sideNav = header && header.querySelector('.side-nav');
  if (!sideNav) return;

  // How long the mouse rests on an icon before its panel shows, so it can cross other icons on the way to a link
  const SHOW_DELAY = 120;
  // How long a panel stays after the mouse left the sidebar
  const HIDE_DELAY = 300;

  const menuButton = header.querySelector('.nav-toggle');
  const userMenu = header.querySelector('.user-nav');
  const groups = [...sideNav.querySelectorAll('.nav-group')];
  const pinButtons = [...sideNav.querySelectorAll('.nav-pin')];
  const drawerMedia = window.matchMedia('(max-width: 1024px)');
  const toggleOf = group => group.querySelector('.nav-group__toggle');

  let shown = groups.find(group => group.classList.contains('is-shown')) || null;
  // The group to go back to when the mouse leaves, null when the panel is not pinned
  let pinned = shown;
  let hovered = false;
  let timer = null;

  function setCookie(name, value) {
    document.cookie = `${name}=${encodeURIComponent(value)}; path=/admin; max-age=31536000; SameSite=Lax`;
  }

  function syncExpanded() {
    menuButton.setAttribute('aria-expanded', header.classList.contains('is-nav-open'));
    const expandedClass = drawerMedia.matches ? 'is-open' : 'is-shown';
    groups.forEach(group => toggleOf(group).setAttribute('aria-expanded', group.classList.contains(expandedClass)));
  }

  function show(group) {
    clearTimeout(timer);
    if (group === shown) return;

    // Focus would be lost with the panel
    if (shown && shown.querySelector('.nav-group__panel').contains(document.activeElement)) toggleOf(shown).focus();
    // The panel slides in only when the menu opens; replayed on every switch it flickers
    header.classList.toggle('is-nav-switching', shown !== null && group !== null);
    shown = group;
    groups.forEach(other => other.classList.toggle('is-shown', other === group));
    syncExpanded();
  }

  function showAfter(delay, group) {
    clearTimeout(timer);
    timer = setTimeout(() => show(group), delay);
  }

  function setPinned(group) {
    pinned = group;
    header.classList.toggle('is-nav-pinned', group !== null);
    setCookie('admin_nav_pinned', group ? '1' : '0');
    const label = group ? sideNav.dataset.unpinLabel : sideNav.dataset.pinLabel;
    pinButtons.forEach(button => {
      button.title = label;
      button.setAttribute('aria-label', label);
    });
    show(group);
  }

  function setDrawerOpen(open) {
    header.classList.toggle('is-nav-open', open);
    syncExpanded();
    if (open) (sideNav.querySelector('.is-open a.is-current') || toggleOf(groups[0])).focus();
  }

  function toggleInDrawer(group) {
    group.classList.toggle('is-open');
    setCookie('admin_nav_groups', groups.filter(other => other.classList.contains('is-open')).map(other => other.dataset.group).join(','));
    syncExpanded();
  }

  // Taps also send pointer events, without a hover to follow
  function onMouse(element, type, handler) {
    element.addEventListener(type, event => {
      if (event.pointerType === 'mouse' && !drawerMedia.matches) handler();
    });
  }

  onMouse(sideNav, 'pointerenter', () => {
    hovered = true;
    clearTimeout(timer);
  });
  onMouse(sideNav, 'pointerleave', () => {
    hovered = false;
    showAfter(HIDE_DELAY, pinned);
  });

  groups.forEach(group => {
    const toggle = toggleOf(group);
    onMouse(toggle, 'pointerenter', () => showAfter(SHOW_DELAY, group));
    onMouse(toggle, 'pointerleave', () => clearTimeout(timer));
    toggle.addEventListener('click', () => {
      if (drawerMedia.matches) toggleInDrawer(group);
      // With the mouse the panel is already there from hovering, so only a tap or a key press closes it
      else show(group === shown && !hovered ? pinned : group);
    });
  });

  pinButtons.forEach(button => button.addEventListener('click', () => setPinned(pinned ? null : shown)));
  menuButton.addEventListener('click', () => setDrawerOpen(!header.classList.contains('is-nav-open')));
  header.querySelector('.side-nav__backdrop').addEventListener('click', () => setDrawerOpen(false));

  sideNav.addEventListener('focusout', event => {
    if (event.relatedTarget && !sideNav.contains(event.relatedTarget)) show(pinned);
  });
  document.addEventListener('click', event => {
    if (userMenu.open && !userMenu.contains(event.target)) userMenu.open = false;
    if (!sideNav.contains(event.target)) show(pinned);
  }, { signal });
  document.addEventListener('keydown', event => {
    if (event.key !== 'Escape') return;
    if (userMenu.open) userMenu.open = false;
    else if (header.classList.contains('is-nav-open')) setDrawerOpen(false);
    else show(pinned);
  }, { signal });
  drawerMedia.addEventListener('change', () => {
    header.classList.remove('is-nav-open');
    syncExpanded();
  }, { signal });
  // Going back to a page left through a panel link restores it with the panel still open
  window.addEventListener('pageshow', event => {
    if (event.persisted) show(pinned);
  }, { signal });
  syncExpanded();
});
