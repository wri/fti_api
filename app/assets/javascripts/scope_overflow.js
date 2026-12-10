// Keeps index scopes on one line: scopes that don't fit move into the "More" dropdown ending the bar
// (active_admin/resource/_scope_more). The selected scope always stays in the bar.
$(document).ready(function() {
  document.querySelectorAll('.table_tools .scopes ul.table_tools_segmented_control').forEach(bar => {
    const more = bar.querySelector(':scope > .scope-more');
    const scopes = [...bar.children].filter(scope => scope !== more);
    if (!more || scopes.length < 3) return;

    const dropdown = more.querySelector('details');
    const menu = more.querySelector('.scope-more__menu');
    const fits = () => more.offsetTop === scopes[0].offsetTop;

    function layout() {
      dropdown.open = false;
      scopes.forEach(scope => bar.insertBefore(scope, more));
      more.hidden = true;
      if (scopes.every(scope => scope.offsetTop === scopes[0].offsetTop)) return;

      more.hidden = false;
      for (let i = scopes.length - 1; i > 0 && !fits(); i--) {
        if (!scopes[i].classList.contains('selected')) menu.prepend(scopes[i]);
      }
      more.hidden = menu.children.length === 0;
    }

    $(document).on('click keydown', event => {
      if (!dropdown.open) return;
      if (event.type === 'click' && !more.contains(event.target)) dropdown.open = false;
      if (event.key === 'Escape') {
        dropdown.open = false;
        $(dropdown).find('summary').trigger('focus');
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
