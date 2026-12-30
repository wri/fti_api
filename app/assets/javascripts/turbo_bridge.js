// Turbo Drive glue. Until Turbo is loaded its events never fire, and onPageLoad is a plain DOM ready handler.
(function() {
  const callbacks = [];
  let initialLoad = true;
  let page = new AbortController();

  // Run fn once per page: on the initial load and after every Turbo visit. Its document and window listeners
  // outlive the page, so they need the signal passed to fn, aborted when Turbo replaces the page.
  window.onPageLoad = function(fn) {
    callbacks.push(fn);
    $(function() { fn(page.signal); });
  };

  document.addEventListener("turbo:before-render", function() {
    page.abort();
    page = new AbortController();
  });

  document.addEventListener("turbo:load", function() {
    // the initial page is already handled by DOM ready handlers
    if (initialLoad) {
      initialLoad = false;
      window.Turbo.config.forms.mode = "off";
      return;
    }

    // ActiveAdmin core and the quill editor only listen for the Turbolinks event
    document.dispatchEvent(new Event("turbolinks:load"));
    callbacks.forEach(function(fn) { fn(page.signal); });
  });
})();
