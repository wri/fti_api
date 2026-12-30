// Light dismiss for <details data-light-dismiss> (column picker, scopes "More"): closes on a click outside it or on Escape
$(document).on('click keydown', event => {
  document.querySelectorAll('details[data-light-dismiss][open]').forEach(details => {
    if (event.type === 'click' && !details.contains(event.target)) details.open = false;
    if (event.key === 'Escape') {
      details.open = false;
      details.querySelector('summary').focus();
    }
  });
});
