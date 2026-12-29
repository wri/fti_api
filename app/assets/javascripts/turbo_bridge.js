// Turbo Drive glue: Turbo is loaded as a separate module (see config/initializers/active_admin.rb).
(function() {
  const callbacks = [];
  let initialLoad = true;

  // Run fn once per page: on the initial load and after every Turbo visit.
  window.onPageLoad = function(fn) {
    callbacks.push(fn);
    $(fn);
  };

  document.addEventListener("turbo:load", function() {
    // the initial page is already handled by DOM ready handlers
    if (initialLoad) {
      initialLoad = false;
      window.Turbo.config.forms.mode = "off";
      return;
    }

    // ActiveAdmin core and the quill editor only listen for the Turbolinks event
    document.dispatchEvent(new Event("turbolinks:load"));
    callbacks.forEach(function(fn) { fn(); });
  });
})();

// Show the browser's own loading state (tab spinner, stop button) during Turbo visits, where the browser does that
// for the Navigation API. Turbo updates the history only after the response, so a no-op replaceState stands in for
// the visit from its start.
(function() {
  if (!window.navigation) return;

  let finish = null;

  function onStop(visit) {
    // Also called when Turbo updates the history after the response, and when a newer visit has replaced this one.
    // Back and forward have already changed the URL, so they load to the end.
    if (visit.response || visit.state !== "started" || visit.action === "restore") return;

    visit.cancel();
    visit.adapter.hideVisitProgressBar();
    document.documentElement.removeAttribute("aria-busy");
  }

  document.addEventListener("turbo:visit", function() {
    const visit = window.Turbo.navigator.currentVisit;

    window.navigation.addEventListener("navigate", function(event) {
      if (!event.canIntercept) return;

      event.intercept({
        scroll: "manual",
        focusReset: "manual",
        handler: function() { return new Promise(function(resolve) { finish = resolve; }); }
      });
      event.signal.addEventListener("abort", function() { onStop(visit); });
    }, { once: true });
    window.history.replaceState(window.history.state, "");
  });

  document.addEventListener("turbo:load", function() {
    if (finish) finish();
  });
})();
