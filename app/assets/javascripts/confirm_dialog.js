// Styled replacement for the browser confirm() on data-confirm links and buttons (jquery_ujs).
// Returning false from jquery_ujs's "confirm" event stops the action; after "OK" it is replayed
// without data-confirm.
(function() {
  // markup comes from app/views/active_admin/_confirm_dialog.html.erb
  function buildDialog(destructive) {
    const template = document.getElementById('confirm-dialog-template');
    const dialog = template.content.firstElementChild.cloneNode(true);

    if (destructive) {
      const ok = dialog.querySelector('.confirm-dialog__ok');
      ok.textContent = ok.dataset.deleteLabel;
      ok.classList.add('danger');
    }

    document.body.appendChild(dialog);
    return dialog;
  }

  function replay($element) {
    const message = $element.attr('data-confirm');
    $element.removeAttr('data-confirm').removeData('confirm');
    $element.is('form') ? $element.trigger('submit') : $element[0].click();
    $element.attr('data-confirm', message);
  }

  $(document).on('confirm', '[data-confirm]', function() {
    const $element = $(this);
    const destructive = String($element.data('method')).toLowerCase() === 'delete';
    const dialog = buildDialog(destructive);

    // set as text, never interpolated: messages can contain user-entered names
    dialog.querySelector('.confirm-dialog__message').textContent = $element.data('confirm');

    dialog.addEventListener('click', event => { if (event.target === dialog) dialog.close(); });
    dialog.addEventListener('close', () => {
      dialog.remove();
      if (dialog.returnValue === 'ok') replay($element);
    });

    dialog.showModal();
    dialog.querySelector(destructive ? '.confirm-dialog__cancel' : '.confirm-dialog__ok').focus();
    return false;
  });
})();
