// Flash messages are shown as toasts (positioned in CSS). Success notices fade out on their own;
// alerts and errors stay until closed.
$(document).ready(function() {
  const container = document.querySelector('body.logged_in .flashes');
  if (!container) return;

  const AUTO_DISMISS_MS = 5000;

  function dismiss(toast) {
    if (toast.classList.contains('is-leaving')) return;
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      toast.remove();
      return;
    }
    toast.classList.add('is-leaving');
    const remove = () => toast.remove();
    toast.addEventListener('animationend', remove, { once: true });
    setTimeout(remove, 400);
  }

  $(container).on('click', '.flash__close', event => dismiss(event.currentTarget.closest('.flash')));

  container.querySelectorAll(':scope > .flash_notice').forEach(toast => {
    let timer = setTimeout(() => dismiss(toast), AUTO_DISMISS_MS);
    toast.addEventListener('mouseenter', () => clearTimeout(timer));
    toast.addEventListener('mouseleave', () => { timer = setTimeout(() => dismiss(toast), AUTO_DISMISS_MS / 2); });
  });
});
