// "Go to page" in the index footer (ActiveAdmin::GoToPageExtension): Enter opens the page, keeping filters, scope and order
$(document).on('keydown', '.pagination_go_to_page input', function(event) {
  if (event.key !== 'Enter') return;

  // the footer sits inside the batch actions form, which Enter would submit
  event.preventDefault();
  if (this.value === '' || !this.reportValidity()) return;

  const url = new URL(window.location.href);
  url.searchParams.set(this.dataset.param, this.valueAsNumber);
  window.location.assign(url);
});
