// Ctrl/⌘ K search dialog (CustomAdminHeader#global_search_dialog). Menu pages are matched here and built
// from admin/global_search/_templates; records come from Admin::GlobalSearchController as rendered groups.
onPageLoad(function(signal) {
  const dialog = document.getElementById('global-search');
  if (!dialog) return;

  const DEBOUNCE_MS = 200;
  const MAX_PAGES = 5;
  const ID_QUERY = /^#?\d+$/;

  const input = dialog.querySelector('.global-search__input');
  const results = dialog.querySelector('.global-search__results');
  const empty = dialog.querySelector('.global-search__empty');
  const pagesTemplate = document.getElementById('global-search-pages-template').content.firstElementChild;
  const resultTemplate = document.getElementById('global-search-result-template').content.firstElementChild;
  const pages = collectMenuPages();
  let timer = null;
  let request = null;
  let activeIndex = -1;
  let shownQuery = '';
  // Enter pressed before the results for the typed query were in: { newTab, tab }. The new tab is opened
  // during the key press, as browsers may block one opened later.
  let pendingOpen = null;

  // { title, path: 'Private sector › Settings › FMUs', href } for every link of the main menu
  function collectMenuPages() {
    const links = document.querySelectorAll('.custom_admin_header .c-nav:not(.user-nav) > .list a[href]');
    return [...links].map(link => {
      const labels = [];
      for (let item = link.closest('li'); item; item = item.parentElement.closest('li')) {
        const label = item.querySelector(':scope > a');
        if (label) labels.unshift(label.textContent.trim());
      }
      return { title: labels[labels.length - 1], path: labels.join(' › '), href: link.getAttribute('href') };
    });
  }

  // lowercase without accents: "parametres" finds "Paramètres"
  function normalize(text) {
    return text.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
  }

  function matchPages(query) {
    if (!query) return [];

    const normalized = normalize(query);
    const tokens = normalized.split(/\s+/);
    const rank = page => (normalize(page.title).startsWith(normalized) ? 0 : 1);
    return pages
      .filter(page => tokens.every(token => normalize(page.path).includes(token)))
      .sort((a, b) => rank(a) - rank(b) || a.title.length - b.title.length)
      .slice(0, MAX_PAGES);
  }

  function buildPagesGroup(matched) {
    const group = pagesTemplate.cloneNode(true);
    matched.forEach(page => {
      const link = resultTemplate.cloneNode(true);
      link.href = page.href;
      link.querySelector('.global-search__result-title').textContent = page.title;
      link.querySelector('.global-search__result-details').textContent = page.path;
      group.append(link);
    });
    return group;
  }

  function resultLinks() {
    return [...results.querySelectorAll('.global-search__result')];
  }

  function setActive(index, scroll) {
    const links = resultLinks();
    activeIndex = links.length ? (index + links.length) % links.length : -1;
    links.forEach((link, i) => link.classList.toggle('is-active', i === activeIndex));
    if (scroll && activeIndex !== -1) links[activeIndex].scrollIntoView({ block: 'nearest' });
  }

  function openLink(link, newTab) {
    if (!link) return;
    newTab ? window.open(link.href, '_blank') : window.location.assign(link.href);
  }

  function openPending() {
    const { newTab, tab } = pendingOpen;
    const link = resultLinks()[activeIndex];
    pendingOpen = null;
    if (!newTab) return openLink(link, false);
    if (tab) link ? tab.location.assign(link.href) : tab.close();
  }

  function render(query, html) {
    const matched = matchPages(query);
    results.replaceChildren();
    if (matched.length) results.append(buildPagesGroup(matched));
    results.insertAdjacentHTML('beforeend', html);
    results.scrollTop = 0;
    empty.hidden = !query || resultLinks().length > 0;
    shownQuery = query;
    setActive(0, false);
    if (pendingOpen) openPending();
  }

  function cancelSearch() {
    clearTimeout(timer);
    timer = null;
    if (request) request.abort();
    request = null;
    dialog.classList.remove('is-loading');
  }

  function search() {
    cancelSearch();

    const query = input.value.trim();
    if (query.length < 2 && !ID_QUERY.test(query)) return render(query, '');

    const controller = new AbortController();
    request = controller;
    dialog.classList.add('is-loading');
    // X-Requested-With: an ended session gets a 401 instead of a redirect to the login page.
    // A failed search shows only the matching pages.
    fetch(`${dialog.dataset.url}?q=${encodeURIComponent(query)}`, {
      headers: { Accept: 'text/html', 'X-Requested-With': 'XMLHttpRequest' },
      signal: controller.signal
    })
      .then(response => (response.ok ? response.text() : ''))
      .catch(() => '')
      .then(html => {
        if (controller.signal.aborted) return;
        request = null;
        dialog.classList.remove('is-loading');
        render(query, html);
      });
  }

  function openActive(newTab) {
    if (!timer && !request) return openLink(resultLinks()[activeIndex], newTab);

    pendingOpen = { newTab, tab: newTab ? window.open('', '_blank') : null };
    if (timer) search();
  }

  function open() {
    if (!dialog.open) dialog.showModal();
    input.focus();
    input.select();
    // results of a search cancelled by closing the dialog
    if (input.value.trim() !== shownQuery) search();
  }

  $('.global-search-open').on('click', open);

  document.addEventListener('keydown', event => {
    // already handled, e.g. Quill's link shortcut in the HTML editors
    if (event.defaultPrevented) return;

    if ((event.ctrlKey || event.metaKey) && !event.altKey && event.key.toLowerCase() === 'k') {
      event.preventDefault();
      open();
    }
  }, { signal });
  signal.addEventListener('abort', cancelSearch);

  dialog.addEventListener('close', () => {
    cancelSearch();
    if (pendingOpen && pendingOpen.tab) pendingOpen.tab.close();
    pendingOpen = null;
  });

  input.addEventListener('input', () => {
    clearTimeout(timer);
    timer = setTimeout(search, DEBOUNCE_MS);
  });

  input.addEventListener('keydown', event => {
    switch (event.key) {
      case 'ArrowDown': setActive(activeIndex + 1, true); break;
      case 'ArrowUp': setActive(activeIndex - 1, true); break;
      case 'Enter': openActive(event.ctrlKey || event.metaKey); break;
      // a search input's Escape would only clear the query
      case 'Escape': dialog.close(); break;
      default: return;
    }
    event.preventDefault();
  });

  // mousemove, not mouseover: the list scrolling under a resting pointer must not steal the selection
  $(results).on('mousemove', '.global-search__result', function() {
    setActive(resultLinks().indexOf(this), false);
  });
});
