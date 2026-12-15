(function() {
  const DEBOUNCE_MS = 200;
  const MAX_PAGES = 5;
  const ID_QUERY = /^#?\d+$/;

  function collectMenuPages() {
    const links = document.querySelectorAll(".custom_admin_header > .c-nav:first-child .list a[href]");
    return Array.from(links).map((link) => {
      const labels = [link.textContent.trim()];
      let item = link.closest("li").parentElement.closest("li");
      while (item) {
        const parentLink = item.querySelector(":scope > a");
        if (parentLink) labels.unshift(parentLink.textContent.trim());
        item = item.parentElement.closest("li");
      }
      return { title: labels[labels.length - 1], path: labels.join(" › "), href: link.getAttribute("href") };
    });
  }

  function matchPages(pages, query) {
    const normalized = query.toLowerCase();
    const tokens = normalized.split(/\s+/).filter(Boolean);
    const rank = (page) => (page.title.toLowerCase().startsWith(normalized) ? 0 : 1);
    return pages
      .filter((page) => tokens.every((token) => page.path.toLowerCase().includes(token)))
      .sort((a, b) => rank(a) - rank(b) || a.title.length - b.title.length)
      .slice(0, MAX_PAGES);
  }

  function buildPagesGroup(title, pages) {
    const section = document.createElement("section");
    section.className = "global-search__group";
    const heading = document.createElement("h3");
    heading.className = "global-search__group-title";
    heading.textContent = title;
    section.appendChild(heading);
    pages.forEach((page) => {
      const link = document.createElement("a");
      link.className = "global-search__result";
      link.href = page.href;
      const titleEl = document.createElement("span");
      titleEl.className = "global-search__result-title";
      titleEl.textContent = page.title;
      const details = document.createElement("span");
      details.className = "global-search__result-details";
      details.textContent = page.path;
      link.appendChild(titleEl);
      link.appendChild(details);
      section.appendChild(link);
    });
    return section;
  }

  function init() {
    const dialog = document.getElementById("global-search");
    if (!dialog) return;

    const input = dialog.querySelector(".global-search__input");
    const results = dialog.querySelector(".global-search__results");
    const pages = collectMenuPages();
    let timer = null;
    let request = null;
    let activeIndex = -1;
    let pendingOpen = null;

    if (/Mac|iPhone|iPad/.test(navigator.platform)) {
      document.querySelectorAll(".global-search-open__shortcut").forEach((el) => { el.textContent = "⌘ K"; });
    }

    function resultLinks() {
      return Array.from(results.querySelectorAll(".global-search__result"));
    }

    function setActive(index, scroll) {
      const links = resultLinks();
      links.forEach((link) => link.classList.remove("is-active"));
      activeIndex = links.length ? (index + links.length) % links.length : -1;
      if (activeIndex >= 0) {
        links[activeIndex].classList.add("is-active");
        if (scroll) links[activeIndex].scrollIntoView({ block: "nearest" });
      }
    }

    function render(query, serverHtml) {
      results.innerHTML = "";
      const matchedPages = matchPages(pages, query);
      if (matchedPages.length) results.appendChild(buildPagesGroup(dialog.dataset.pagesTitle, matchedPages));
      results.insertAdjacentHTML("beforeend", serverHtml);
      if (!resultLinks().length) {
        const empty = document.createElement("p");
        empty.className = "global-search__empty";
        empty.textContent = dialog.dataset.noResults;
        results.appendChild(empty);
      }
      setActive(0);
      if (pendingOpen) {
        const newTab = pendingOpen.newTab;
        pendingOpen = null;
        openLink(resultLinks()[0], newTab);
      }
    }

    function search() {
      timer = null;
      const query = input.value.trim();
      if (request) request.abort();
      request = null;
      dialog.classList.remove("is-loading");

      if (!query) {
        results.innerHTML = "";
        activeIndex = -1;
        pendingOpen = null;
        return;
      }
      if (query.length < 2 && !ID_QUERY.test(query)) {
        render(query, "");
        return;
      }

      const controller = new AbortController();
      request = controller;
      dialog.classList.add("is-loading");
      fetch(dialog.dataset.url + "?q=" + encodeURIComponent(query), {
        headers: { Accept: "text/html" },
        credentials: "same-origin",
        signal: controller.signal
      })
        .then((response) => {
          if (!response.ok) throw new Error("Search failed with status " + response.status);
          return response.text();
        })
        .then((html) => {
          if (request !== controller) return;
          request = null;
          dialog.classList.remove("is-loading");
          render(query, html);
        })
        .catch((error) => {
          if (error.name === "AbortError") return;
          dialog.classList.remove("is-loading");
          render(query, "");
        });
    }

    function open() {
      if (!dialog.open) dialog.showModal();
      input.focus();
      input.select();
    }

    function openLink(link, newTab) {
      if (!link) return;
      if (newTab) {
        window.open(link.href, "_blank");
      } else {
        window.location.href = link.href;
      }
    }

    document.querySelectorAll(".global-search-open").forEach((button) => {
      button.addEventListener("click", open);
    });

    document.addEventListener("keydown", (event) => {
      if ((event.ctrlKey || event.metaKey) && !event.altKey && event.key.toLowerCase() === "k") {
        event.preventDefault();
        open();
      }
    });

    input.addEventListener("input", () => {
      clearTimeout(timer);
      timer = setTimeout(search, DEBOUNCE_MS);
    });

    input.addEventListener("keydown", (event) => {
      if (event.key === "ArrowDown") {
        event.preventDefault();
        setActive(activeIndex + 1, true);
      } else if (event.key === "ArrowUp") {
        event.preventDefault();
        setActive(activeIndex - 1, true);
      } else if (event.key === "Enter") {
        event.preventDefault();
        const newTab = event.ctrlKey || event.metaKey;
        if (timer) {
          clearTimeout(timer);
          pendingOpen = { newTab: newTab };
          search();
        } else if (request) {
          pendingOpen = { newTab: newTab };
        } else {
          openLink(resultLinks()[activeIndex], newTab);
        }
      }
    });

    results.addEventListener("mousemove", (event) => {
      const link = event.target.closest(".global-search__result");
      if (link) setActive(resultLinks().indexOf(link), false);
    });
  }

  document.addEventListener("DOMContentLoaded", init);
})();
