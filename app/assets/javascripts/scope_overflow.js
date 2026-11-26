// Keeps index scopes on one line: scopes that don't fit move into a "More" dropdown.
// The selected scope always stays in the bar.
$(document).ready(function() {
  const label = ($('#admin-js-i18n').data() || {}).more || 'More';

  document.querySelectorAll('.table_tools .scopes ul.table_tools_segmented_control').forEach(bar => {
    const scopes = [...bar.children];
    if (scopes.length < 3) return;

    const more = document.createElement('li');
    more.className = 'scope scope-more';
    const toggle = document.createElement('button');
    toggle.type = 'button';
    toggle.className = 'table_tools_button scope-more__toggle';
    toggle.setAttribute('aria-expanded', 'false');
    toggle.textContent = label;
    const menu = document.createElement('ul');
    menu.className = 'scope-more__menu';
    menu.hidden = true;
    more.append(toggle, menu);
    bar.appendChild(more);

    const fits = () => more.offsetTop === scopes[0].offsetTop;

    function setOpen(open) {
      menu.hidden = !open;
      toggle.setAttribute('aria-expanded', String(open));
    }

    function layout() {
      setOpen(false);
      scopes.forEach(scope => bar.insertBefore(scope, more));
      more.hidden = true;
      if (scopes.every(scope => scope.offsetTop === scopes[0].offsetTop)) return;

      more.hidden = false;
      for (let i = scopes.length - 1; i > 0 && !fits(); i--) {
        if (!scopes[i].classList.contains('selected')) menu.prepend(scopes[i]);
      }
      more.hidden = menu.children.length === 0;
    }

    toggle.addEventListener('click', () => setOpen(menu.hidden));
    document.addEventListener('click', event => { if (!more.contains(event.target)) setOpen(false); });
    document.addEventListener('keydown', event => {
      if (event.key === 'Escape' && !menu.hidden) {
        setOpen(false);
        toggle.focus();
      }
    });

    // relayout only on width changes; layout() itself changes the toolbar height
    let frame = null;
    let width = null;
    new ResizeObserver(([entry]) => {
      if (entry.contentRect.width === width) return;
      width = entry.contentRect.width;
      if (frame === null) frame = requestAnimationFrame(() => { frame = null; layout(); });
    }).observe(bar.closest('.table_tools'));

    layout();
  });
});
