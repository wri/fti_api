// On narrow screens the sidebar stacks above the content (admin_theme/_components.scss) and its sections open on tap
onPageLoad(function() {
  const sidebar = document.getElementById('sidebar');
  if (!sidebar) return;

  const isStacked = () => getComputedStyle(sidebar).float === 'none';

  $(sidebar).on('click', '.sidebar_section > h3', function() {
    if (isStacked()) this.parentElement.classList.toggle('is-open');
  });
});
